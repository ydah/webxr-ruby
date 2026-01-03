# frozen_string_literal: true

module WebXR
  # XRLayer - Base class for XR rendering layers
  class Layer < JSWrapper
    # @param js_layer [JS::Object] The XRLayer JavaScript object
    def initialize(js_layer)
      super(js_layer)
    end

    # Wrap a JS layer object in the appropriate Ruby class
    # @param js_layer [JS::Object] The JavaScript layer object
    # @return [Layer, WebGLLayer]
    def self.wrap(js_layer)
      return nil if js_layer.nil?

      # Check the constructor name to determine the type
      constructor_name = js_layer[:constructor][:name].to_s

      case constructor_name
      when "XRWebGLLayer"
        WebGLLayer.wrap(js_layer)
      else
        new(js_layer)
      end
    end
  end
end
