# frozen_string_literal: true

module WebXR
  # Base class for wrapping JavaScript objects
  # Provides common utilities for JS interop via ruby.wasm
  class JSWrapper
    # @return [JS::Object] The wrapped JavaScript object
    attr_reader :js

    # @param js_object [JS::Object] The JavaScript object to wrap
    def initialize(js_object)
      @js = js_object
    end

    # Check if the wrapped JS object is nil/undefined
    # @return [Boolean]
    def nil?
      Interop.presence(@js).nil?
    end

    # Lets wrappers be passed directly to JS::Object#call and friends
    # @return [JS::Object]
    def to_js
      @js
    end

    # Two wrappers are equal when they wrap the same JavaScript object
    # @return [Boolean]
    def ==(other)
      return true if equal?(other)

      other.is_a?(JSWrapper) && !nil? && !other.nil? && @js.strictly_eql?(other.js)
    end
    alias eql? ==

    # @return [Integer]
    def hash
      nil? ? super : Interop.object_id_of(@js).hash
    end

    protected

    # Safely get a JS property
    # @param name [String, Symbol] Property name
    # @return [JS::Object, nil]
    # @raise [Error] If the JS getter throws
    def js_prop(name)
      Interop.presence(@js[name])
    rescue JS::Error => e
      raise Error.from_js(e)
    end

    # Set a JS property
    # @param name [String, Symbol] Property name
    # @param value [Object] The new value
    # @raise [Error] If the JS setter throws
    def js_set(name, value)
      @js[name] = value
    rescue JS::Error => e
      raise Error.from_js(e)
    end

    # Get a JS property as a Ruby String
    # @param name [String, Symbol] Property name
    # @return [String, nil]
    def js_string(name)
      js_prop(name)&.to_s
    end

    # Get a JS property as a Ruby Float
    # @param name [String, Symbol] Property name
    # @return [Float, nil]
    def js_float(name)
      js_prop(name)&.to_f
    end

    # Get a JS property as a Ruby Integer
    # @param name [String, Symbol] Property name
    # @return [Integer, nil]
    def js_int(name)
      js_prop(name)&.to_i
    end

    # Get a JS property as a Ruby Boolean
    # @param name [String, Symbol] Property name
    # @return [Boolean]
    def js_bool(name)
      js_prop(name) == true
    end

    # Get a JS Float32Array property as Ruby Floats
    # @param name [String, Symbol] Property name
    # @return [Array<Float>]
    def js_floats(name)
      array = js_prop(name)
      array ? Interop.numbers(array, :Float32Array) : []
    end

    # Get a JS Uint32Array property as Ruby Integers
    # @param name [String, Symbol] Property name
    # @return [Array<Integer>]
    def js_uints(name)
      array = js_prop(name)
      array ? Interop.numbers(array, :Uint32Array) : []
    end

    # Get a JS DOMPoint property as a Hash
    # @param name [String, Symbol] Property name
    # @return [Hash, nil] Hash with :x, :y, :z, :w keys
    def js_point(name)
      point = js_prop(name)
      point && point_to_hash(point)
    end

    # Call a JS method on the wrapped object
    # @param method [String, Symbol] Method name
    # @param args [Array] Arguments to pass
    # @return [JS::Object, nil]
    # @raise [NotSupportedError] If the browser does not have the method
    # @raise [Error] If the JS method throws
    def js_call(method, *args)
      Interop.presence(@js.call(method, *args))
    rescue JS::Error => e
      raise NotSupportedError, "#{method} is not supported by this browser" unless js_prop(method)

      raise Error.from_js(e)
    end

    # Wait for a JS Promise and return the result
    # @param promise [JS::Object] A JavaScript Promise
    # @return [JS::Object, nil] The resolved value
    # @raise [Error] If the promise is rejected
    def js_await(promise)
      promise && Interop.presence(Interop.await(promise))
    rescue JS::Error => e
      raise Error.from_js(e)
    end

    # Construct an instance of a global JS class
    # @param class_name [Symbol] Name of the JS class
    # @return [JS::Object]
    # @raise [NotSupportedError] If the browser does not have the class
    # @raise [Error] If the constructor throws
    def js_new(class_name, *args)
      JS.global[class_name].new(*args)
    rescue JS::Error => e
      raise NotSupportedError, "#{class_name} is not supported by this browser" if JS.global[class_name] == nil

      raise Error.from_js(e)
    end

    # Convert a Ruby Hash to a JS object, with snake_case keys converted to camelCase
    # @param hash [Hash] Ruby hash to convert
    # @return [JS::Object]
    def to_js_object(hash)
      hash.each_with_object(JS.eval("return {}")) do |(key, value), object|
        object[camelize(key)] = to_js_value(value) unless value.nil?
      end
    end

    # Convert a JS array-like object to a Ruby Array
    # @param js_array [JS::Object] JavaScript array
    # @return [Array<JS::Object>]
    def js_array_to_a(js_array)
      return [] if js_array.nil?

      Array.new(js_array[:length].to_i) { |i| js_array[i] }
    end

    # @param point [JS::Object] A JS DOMPoint
    # @return [Hash] Hash with :x, :y, :z, :w keys
    def point_to_hash(point)
      { x: point[:x].to_f, y: point[:y].to_f, z: point[:z].to_f, w: point[:w].to_f }
    end

    # Create a DOMPointReadOnly from a hash
    # @param hash [Hash] Hash with :x, :y, :z, :w keys
    # @return [JS::Object]
    def create_dom_point(hash)
      js_new(:DOMPointReadOnly, hash[:x] || 0, hash[:y] || 0, hash[:z] || 0, hash[:w] || 1)
    end

    def to_js_value(value)
      case value
      when Hash
        to_js_object(value)
      when Array
        value.map { |item| to_js_value(item) }.to_js
      when Symbol
        value.to_s
      else
        value
      end
    end

    def camelize(key)
      key.to_s.gsub(/_([a-z])/) { Regexp.last_match(1).upcase }
    end
  end

  # Base class for wrappers around JS Set-like objects
  class JSSet < JSWrapper
    include Collection

    # @return [Integer]
    def size
      nil? ? 0 : js_int(:size) || 0
    end
    alias length size

    # @return [Boolean]
    def empty?
      size.zero?
    end

    # Items are copied out of JS first, so the block may raise, break or await
    # @return [Enumerator, self]
    def each
      return enum_for(:each) { size } unless block_given?

      js_array_to_a(JS.global[:Array].call(:from, @js)).each { |item| yield wrap_item(item) } unless nil?
      self
    end
  end
end
