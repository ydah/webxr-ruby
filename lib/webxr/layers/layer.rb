# frozen_string_literal: true

module WebXR
  # XRLayer - Base class for XR rendering layers
  class Layer < JSWrapper
    # @param js_layer [JS::Object] The XRLayer JavaScript object
    # @param session [Session, nil] The session, whose end removes the redraw handlers
    def initialize(js_layer, session = nil)
      super(js_layer)
      @session = session
    end

    # Wrap a JS layer object in the appropriate Ruby class
    # @param js_layer [JS::Object] The JavaScript layer object
    # @return [Layer, WebGLLayer, CompositionLayer]
    def self.wrap(js_layer)
      return nil if js_layer.nil?

      # Check the constructor name to determine the type
      constructor = js_layer[:constructor]
      constructor_name = constructor.nil? ? "" : constructor[:name].to_s

      case constructor_name
      when "XRWebGLLayer"
        WebGLLayer.wrap(js_layer)
      when "XRProjectionLayer"
        ProjectionLayer.new(js_layer)
      when "XRQuadLayer"
        QuadLayer.new(js_layer)
      when "XRCylinderLayer"
        CylinderLayer.new(js_layer)
      when "XREquirectLayer"
        EquirectLayer.new(js_layer)
      when "XRCubeLayer"
        CubeLayer.new(js_layer)
      when "XRFisheyeLayer"
        FisheyeLayer.new(js_layer)
      when "XRCompositionLayer"
        CompositionLayer.new(js_layer)
      else
        new(js_layer)
      end
    end
  end
end
