# frozen_string_literal: true

# Mock of the js gem for testing outside of ruby.wasm.
# It reproduces the traits that differ from plain Ruby objects: every value read
# from JS is a JS::Object, false is truthy, and null and undefined are not nil?.
# spec/wasm runs against the real thing.
module JS
  class Object
    def self.wrap(value)
      value.is_a?(Object) || value.is_a?(Class) ? value : new(value)
    end

    attr_reader :value

    # @param value [Hash, Array, Proc, String, Numeric, Boolean, nil, :undefined]
    def initialize(value = {})
      @value = value
    end

    def [](key)
      member = case value
               when Hash then value.fetch(key.to_s, :undefined)
               when Array then key.to_s == "length" ? value.size : value.fetch(Integer(key), :undefined)
               when nil, :undefined then raise Error.of("TypeError", "cannot read properties of #{self}")
               else :undefined
               end
      Object.wrap(member)
    end

    def []=(key, member)
      value[key.to_s] = member.to_js
    end

    def call(method, *args)
      args = args.map(&:to_js)
      return Object.wrap(value.push(*args).size) if value.is_a?(Array) && method == :push

      function = self[method].value
      raise Error.of("TypeError", "#{method} is not a function") unless function.is_a?(Proc)

      Object.wrap(function.call(*args))
    end

    def apply(*args)
      Object.wrap(value.call(*args.map(&:to_js)))
    end

    def await
      raise value if value.is_a?(Error)

      self
    end

    def nil?
      false
    end

    def ==(other)
      return false unless other.respond_to?(:to_js)

      other = other.to_js
      return true if [self, other].all? { |object| [nil, :undefined].include?(object.value) }

      value.is_a?(Hash) || value.is_a?(Array) ? value.equal?(other.value) : value == other.value
    end

    def strictly_eql?(other)
      equal?(other) || value.equal?(other.value)
    end

    def typeof
      case value
      when Proc then "function"
      when String then "string"
      when Numeric then "number"
      when true, false then "boolean"
      when :undefined then "undefined"
      else "object"
      end
    end

    def to_js = self
    def to_s = value.nil? ? "null" : value.to_s
    def to_f = value.is_a?(Numeric) ? value.to_f : 0.0
    def to_i = value.is_a?(Numeric) ? value.to_i : 0
  end

  class Error < StandardError
    def self.of(name, message)
      new(Object.new({ "name" => name, "message" => message }))
    end

    def initialize(exception)
      @exception = exception
      super("#{exception[:name]}: #{exception[:message]}")
    end
  end

  class << self
    def global
      @global ||= create_default_global
    end

    def eval(code)
      case code
      when "return {}"
        Object.new({})
      when WebXR::Interop::HELPERS_SOURCE
        Object.new({
          "encode" => ->(array, type) { encode(array.value, type.to_s) },
          "transform" => ->(*coordinates) {
            MockXRRigidTransform.new(*coordinates.each_slice(4).map { |x, y, z, w| Object.new({ "x" => x, "y" => y, "z" => z, "w" => w }) })
          }
        }).tap do |helpers|
          helpers[:function] = lambda do |handler|
            lambda do |*args|
              helpers[:arguments] = args
              handler.apply
            end
          end
        end
      else
        raise ArgumentError, "unexpected JS code: #{code}"
      end
    end

    private

    def encode(numbers, type)
      [numbers.map { |number| number.to_js.value }.pack(type == "Float32Array" ? "e*" : "V*")].pack("m0")
    end

    def create_default_global
      Object.new({
        "navigator" => Object.new({
          "xr" => :undefined # WebXR not available by default in tests
        }),
        "console" => Object.new({ "error" => ->(message) { raise message.to_s }, "warn" => ->(message) { } }),
        "Array" => Object.new({ "from" => ->(iterable) { iterable.value.is_a?(Array) ? iterable : iterable.call(:values) } }),
        "WeakMap" => MockWeakMap,
        "Float32Array" => MockTypedArray,
        "DOMPointReadOnly" => MockDOMPointReadOnly,
        "XRRigidTransform" => MockXRRigidTransform,
        "XRWebGLLayer" => MockXRWebGLLayer,
        "XRWebGLBinding" => MockXRWebGLBinding,
        "XRGPUBinding" => MockXRGPUBinding,
        "XRMediaBinding" => MockXRMediaBinding
      })
    end
  end

  class MockWeakMap
    def self.new
      map = {}.compare_by_identity
      Object.new({
        "get" => ->(key) { map.fetch(key.value, :undefined) },
        "set" => ->(key, id) { map[key.value] = id }
      })
    end
  end

  class MockTypedArray
    def self.new(length)
      Object.new(Array.new(length, 0.0))
    end
  end

  # Mock classes
  class MockDOMPointReadOnly
    def self.new(x = 0, y = 0, z = 0, w = 1)
      Object.new({
        "x" => x,
        "y" => y,
        "z" => z,
        "w" => w
      })
    end
  end

  class MockXRRigidTransform
    IDENTITY = [1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0].freeze

    def self.new(position = Object.new, orientation = Object.new)
      transform = Object.new({
        "position" => dom_point(position),
        "orientation" => dom_point(orientation),
        "matrix" => IDENTITY
      })
      # Identity is its own inverse
      transform[:inverse] = transform
      transform
    end

    def self.dom_point(init)
      Object.new({ "x" => 0.0, "y" => 0.0, "z" => 0.0, "w" => 1.0 }.merge(init.value))
    end
  end

  class MockXRWebGLLayer
    def self.new(_session, _context, options)
      Object.new({
        "antialias" => options[:antialias],
        "ignoreDepthValues" => options[:ignoreDepthValues],
        "fixedFoveation" => nil,
        "framebuffer" => Object.new({}),
        "framebufferWidth" => 1920,
        "framebufferHeight" => 1080,
        "getViewport" => ->(view) {
          Object.new({ "x" => 0, "y" => 0, "width" => 960, "height" => 1080 })
        }
      })
    end
  end

  class MockXRWebGLBinding
    def self.new(session, context)
      Object.new({
        "nativeProjectionScaleFactor" => 1.0,
        "createProjectionLayer" => ->(options) { MockLayer.projection },
        "createQuadLayer" => ->(options) { MockLayer.quad },
        "createCylinderLayer" => ->(options) { MockLayer.cylinder },
        "createEquirectLayer" => ->(options) { MockLayer.equirect },
        "createCubeLayer" => ->(options) { MockLayer.cube },
        "getSubImage" => ->(layer, frame, eye) { MockLayer.webgl_sub_image },
        "getViewSubImage" => ->(layer, view) { MockLayer.webgl_sub_image },
        "getReflectionCubeMap" => ->(probe) { Object.new({}) },
        "getCameraImage" => ->(camera) { Object.new({}) },
        "getDepthInformation" => ->(view) { MockLayer.webgl_depth_information },
        "foveateBoundTexture" => ->(target, fixed_foveation) { }
      })
    end
  end

  class MockXRGPUBinding
    def self.new(session, device)
      Object.new({
        "nativeProjectionScaleFactor" => 1.0,
        "usesDepthValues" => true,
        "createProjectionLayer" => ->(options) { MockLayer.projection },
        "createQuadLayer" => ->(options) { MockLayer.quad },
        "createCylinderLayer" => ->(options) { MockLayer.cylinder },
        "createEquirectLayer" => ->(options) { MockLayer.equirect },
        "createCubeLayer" => ->(options) { MockLayer.cube },
        "getSubImage" => ->(layer, frame, eye) { MockLayer.gpu_sub_image },
        "getViewSubImage" => ->(layer, view) { MockLayer.gpu_sub_image },
        "getPreferredColorFormat" => -> { "bgra8unorm" }
      })
    end
  end

  class MockXRMediaBinding
    def self.new(session)
      Object.new({
        "createQuadLayer" => ->(media, options) { MockLayer.quad },
        "createCylinderLayer" => ->(media, options) { MockLayer.cylinder },
        "createEquirectLayer" => ->(media, options) { MockLayer.equirect }
      })
    end
  end

  class MockLayer
    def self.projection
      layer("XRProjectionLayer", {
        "textureWidth" => 1024,
        "textureHeight" => 1024,
        "textureArrayLength" => 2,
        "ignoreDepthValues" => false,
        "deltaPose" => JS::MockXRRigidTransform.new
      })
    end

    def self.quad
      layer("XRQuadLayer", {
        "space" => Object.new({}),
        "transform" => MockXRRigidTransform.new,
        "width" => 1.0,
        "height" => 0.5
      })
    end

    def self.cylinder
      layer("XRCylinderLayer", {
        "radius" => 2.0,
        "centralAngle" => 1.57,
        "aspectRatio" => 1.5
      })
    end

    def self.equirect
      layer("XREquirectLayer", {
        "radius" => 3.0,
        "centralHorizontalAngle" => 3.14,
        "upperVerticalAngle" => 1.0,
        "lowerVerticalAngle" => -1.0
      })
    end

    def self.cube
      layer("XRCubeLayer", {
        "space" => Object.new({}),
        "orientation" => Object.new({ "x" => 0, "y" => 0, "z" => 0, "w" => 1 })
      })
    end

    def self.webgl_sub_image
      Object.new({
        "viewport" => Object.new({ "x" => 0, "y" => 0, "width" => 320, "height" => 240 }),
        "colorTexture" => Object.new({}),
        "depthStencilTexture" => Object.new({}),
        "motionVectorTexture" => nil,
        "imageIndex" => 0,
        "colorTextureWidth" => 320,
        "colorTextureHeight" => 240,
        "depthStencilTextureWidth" => 160,
        "depthStencilTextureHeight" => 120
      })
    end

    def self.gpu_sub_image
      Object.new({
        "viewport" => Object.new({ "x" => 0, "y" => 0, "width" => 320, "height" => 240 }),
        "colorTexture" => Object.new({}),
        "depthStencilTexture" => Object.new({}),
        "motionVectorTexture" => Object.new({}),
        "getViewDescriptor" => -> {
          Object.new({ "dimension" => "2d", "arrayLayerCount" => 1 })
        }
      })
    end

    def self.webgl_depth_information
      Object.new({
        "width" => 640,
        "height" => 480,
        "texture" => Object.new({}),
        "textureType" => "texture",
        "imageIndex" => 0,
        "rawValueToMeters" => 1.0,
        "getDepthInMeters" => ->(x, y) { 0.75 }
      })
    end

    def self.layer(name, props)
      Object.new({
        "constructor" => Object.new({ "name" => name }),
        "layout" => "stereo",
        "blendTextureSourceAlpha" => false,
        "forceMonoPresentation" => false,
        "opacity" => 1.0,
        "mipLevels" => 1,
        "quality" => "default",
        "chromaticAberrationCorrection" => true,
        "fixedFoveation" => 0.5,
        "needsRedraw" => true,
        "destroy" => -> { },
        "addEventListener" => ->(event, callback) { },
        "removeEventListener" => ->(event, callback) { }
      }.merge(props))
    end
  end
end

[Integer, Float, String, TrueClass, FalseClass, Proc, NilClass].each do |klass|
  klass.define_method(:to_js) { JS::Object.new(self) }
end

class Array
  def to_js = JS::Object.new(map(&:to_js))
end

class Hash
  def to_js = JS::Object.new(to_h { |key, value| [key.to_s, value.to_js] })
end
