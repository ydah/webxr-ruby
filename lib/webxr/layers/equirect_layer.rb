# frozen_string_literal: true

module WebXR
  # XREquirectLayer - Equirectangular composition layer
  class EquirectLayer < QuadLayer
    # @return [Float, nil]
    def radius
      js_float(:radius)
    end

    # @param value [Float]
    # @return [void]
    def radius=(value)
      js_set(:radius, value)
    end

    # @return [Float, nil]
    def central_horizontal_angle
      js_float(:centralHorizontalAngle)
    end

    # @param value [Float]
    # @return [void]
    def central_horizontal_angle=(value)
      js_set(:centralHorizontalAngle, value)
    end

    # @return [Float, nil]
    def upper_vertical_angle
      js_float(:upperVerticalAngle)
    end

    # @param value [Float]
    # @return [void]
    def upper_vertical_angle=(value)
      js_set(:upperVerticalAngle, value)
    end

    # @return [Float, nil]
    def lower_vertical_angle
      js_float(:lowerVerticalAngle)
    end

    # @param value [Float]
    # @return [void]
    def lower_vertical_angle=(value)
      js_set(:lowerVerticalAngle, value)
    end
  end
end
