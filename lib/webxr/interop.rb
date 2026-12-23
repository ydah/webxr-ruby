# frozen_string_literal: true

module WebXR
  # Low-level helpers for crossing the Ruby/JavaScript boundary in ruby.wasm
  # @api private
  module Interop
    # Every property read or write costs a Wasm/JS round trip, so these functions move
    # many numbers in one. #encode sends the bytes of an array as a base64 string.
    # The chunk size keeps fromCharCode.apply below engines' argument limits.
    HELPERS_SOURCE = <<~JS
      return {
        encode(array, type) {
          const typed = array instanceof globalThis[type] ? array : globalThis[type].from(array);
          const bytes = new Uint8Array(typed.buffer, typed.byteOffset, typed.byteLength);
          let binary = "";
          for (let i = 0; i < bytes.length; i += 8192) {
            binary += String.fromCharCode.apply(null, bytes.subarray(i, i + 8192));
          }
          return btoa(binary);
        },
        transform(px, py, pz, pw, ox, oy, oz, ow) {
          return new XRRigidTransform({ x: px, y: py, z: pz, w: pw }, { x: ox, y: oy, z: oz, w: ow });
        },
        multiply(a, b) {
          const { x, y, z, w } = a.orientation;
          const p = a.position, q = b.position, o = b.orientation;
          // Rotates q by the orientation of a: q + 2w(v × q) + 2v × (v × q), where v = (x, y, z)
          const tx = 2 * (y * q.z - z * q.y), ty = 2 * (z * q.x - x * q.z), tz = 2 * (x * q.y - y * q.x);
          return new XRRigidTransform({
            x: p.x + q.x + w * tx + y * tz - z * ty,
            y: p.y + q.y + w * ty + z * tx - x * tz,
            z: p.z + q.z + w * tz + x * ty - y * tx,
            w: 1
          }, {
            x: w * o.x + x * o.w + y * o.z - z * o.y,
            y: w * o.y - x * o.z + y * o.w + z * o.x,
            z: w * o.z + x * o.y - y * o.x + z * o.w,
            w: w * o.w - x * o.x - y * o.y - z * o.z
          });
        },
        // ruby.wasm never releases the arguments it passes to a Proc, so the Proc fetches them itself
        function(handler) {
          return (...args) => {
            this.arguments = args;
            handler();
          };
        }
      }
    JS

    UNPACK_FORMATS = { Float32Array: "e*", Uint32Array: "V*" }.freeze

    @idle_fibers = []
    @last_object_id = 0
    @nested = false

    class << self
      # JS null and undefined are JS::Object instances whose #nil? is false.
      # They do compare loosely equal to nil.
      # @return [JS::Object, nil]
      def presence(value)
        value == nil ? nil : value
      end

      # @param array [JS::Object] Typed array or array-like of numbers
      # @param type [Symbol] :Float32Array or :Uint32Array
      # @return [Array<Numeric>]
      def numbers(array, type)
        helpers.call(:encode, array, type.to_s).to_s.unpack1("m").unpack(UNPACK_FORMATS.fetch(type))
      end

      # @param coordinates [Array<Numeric>] x, y, z, w of the position, then of the orientation
      # @return [JS::Object] XRRigidTransform
      # @raise [Error] If the coordinates are invalid
      def rigid_transform(*coordinates)
        helpers.call(:transform, *coordinates)
      rescue JS::Error => e
        raise Error.from_js(e)
      end

      # @param first [JS::Object] XRRigidTransform
      # @param second [JS::Object] XRRigidTransform, applied before the first
      # @return [JS::Object] XRRigidTransform
      def multiply(first, second)
        helpers.call(:multiply, first, second)
      end

      # Identity of a JS object, stable for as long as the object lives.
      # @return [Integer]
      def object_id_of(js_object)
        @object_ids ||= JS.global[:WeakMap].new
        id = presence(@object_ids.call(:get, js_object))
        return id.to_i if id

        @last_object_id += 1
        @object_ids.call(:set, js_object, @last_object_id)
        @last_object_id
      end

      # @param promise [JS::Object]
      # @return [JS::Object] The resolved value
      # @raise [Error] If called where waiting would abort the VM
      def await(promise)
        if @nested
          raise Error, "cannot wait for a promise in a callback that was triggered synchronously by a Ruby call"
        end

        promise.await
      end

      # Convert a block to a JS function that is safe to call from the browser.
      # Keep the returned object to unregister it: every conversion of a Proc
      # creates a distinct JS function.
      # @return [JS::Object]
      def callback(&block)
        function { |*args| run { block.call(*args) } }
      end

      # Convert a block to a JS function. The block must call .run to be safe to call from the browser.
      # @return [JS::Object]
      def function
        helpers.call(:function, proc do
          args = helpers[:arguments]
          yield(*Array.new(args[:length].to_i) { |i| args[i] })
          nil
        end)
      end

      # Run a block on behalf of a JS caller.
      #
      # An exception escaping into JS aborts the whole Ruby VM, so exceptions are
      # reported to the browser console. The block runs in its own fiber so that it
      # can await promises, except when Ruby called the JS that called us: switching
      # fibers across that JS frame aborts the VM too.
      # @return [void]
      def run(&block)
        return run_nested(&block) if nested?

        main = Fiber.current
        fiber = @idle_fibers.pop || Fiber.new do |job|
          loop do
            guard(&job)
            @idle_fibers << Fiber.current
            job = main.transfer
          end
        end
        fiber.transfer(block)
        nil
      end

      private

      def helpers
        @helpers ||= JS.eval(HELPERS_SOURCE)
      end

      # Neither exceptions nor fiber switches can happen across the outer JS frame,
      # so the flag needs no protection from concurrent callbacks.
      def run_nested(&block)
        outer = @nested
        @nested = true
        guard(&block)
      ensure
        @nested = outer
      end

      # A callback invoked by the browser has no Ruby frames below it. The frames
      # above that are nested?, run, the block of .function and the proc calling it.
      def nested?
        !caller_locations(4, 1).to_a.empty?
      end

      def guard
        yield
        nil
      rescue Exception => e
        JS.global[:console].call(:error, describe(e))
        nil
      end

      # Ruby loads libraries to format some errors, which fails on pages that
      # redefine require_relative to load files over HTTP, and aborts the VM of
      # Ruby 3.4 in nested calls.
      def describe(error)
        @nested ? summarize(error) : error.full_message(highlight: false)
      rescue Exception
        summarize(error)
      end

      def summarize(error)
        ["#{error.class}: #{error.message}", *error.backtrace].join("\n\tfrom ")
      end
    end
  end
end
