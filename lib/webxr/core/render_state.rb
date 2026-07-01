# frozen_string_literal: true

module WebXR
  # XRRenderState - Contains render configuration for a session
  class RenderState < JSWrapper
    # @param js_render_state [JS::Object] The XRRenderState JavaScript object
    def initialize(js_render_state)
      super(js_render_state)
    end

    # Get the near depth plane distance
    # @return [Float]
    def depth_near
      js_float(:depthNear) || 0.1
    end

    # Get the far depth plane distance
    # @return [Float]
    def depth_far
      js_float(:depthFar) || 1000.0
    end

    # Get the inline vertical field of view (for inline sessions)
    # @return [Float, nil] Field of view in radians
    def inline_vertical_field_of_view
      js_float(:inlineVerticalFieldOfView)
    end

    # Get the base XR layer
    # @return [WebGLLayer, nil]
    def base_layer
      js_layer = js_prop(:baseLayer)
      return nil if js_layer.nil?

      WebGLLayer.wrap(js_layer)
    end

    # Get all layers (for multi-layer rendering)
    # @return [Array<Layer>]
    def layers
      js_layers = js_prop(:layers)
      return [] if js_layers.nil?

      js_array_to_a(js_layers).map { |l| Layer.wrap(l) }
    end

    # Check whether passthrough camera content is fully obscured.
    # @return [Boolean]
    def passthrough_fully_obscured?
      js_bool(:passthroughFullyObscured)
    end
  end
end
