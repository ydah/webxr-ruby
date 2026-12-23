# frozen_string_literal: true

module WebXR
  # XRFisheyeLayer - Fisheye video composition layer
  class FisheyeLayer < QuadLayer
    # @return [Float, nil]
    def visible_field_of_view
      js_float(:visibleFieldOfView)
    end

    # @param value [Float]
    # @return [void]
    def visible_field_of_view=(value)
      js_set(:visibleFieldOfView, value)
    end
  end
end
