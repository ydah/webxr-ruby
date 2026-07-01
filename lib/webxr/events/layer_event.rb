# frozen_string_literal: true

module WebXR
  # XRLayerEvent - Event fired by composition layers.
  class LayerEvent < JSWrapper
    # @return [String, nil]
    def type
      js_string(:type)
    end

    # @return [Layer, nil]
    def layer
      js_layer = js_prop(:layer)
      return nil if js_layer.nil?

      Layer.wrap(js_layer)
    end

    # @return [Float, nil]
    def time_stamp
      js_float(:timeStamp)
    end

    # @return [Boolean]
    def trusted?
      js_bool(:isTrusted)
    end
  end
end
