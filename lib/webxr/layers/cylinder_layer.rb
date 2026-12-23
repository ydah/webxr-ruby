# frozen_string_literal: true

module WebXR
  # XRCylinderLayer - Curved cylindrical composition layer
  class CylinderLayer < QuadLayer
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
    def central_angle
      js_float(:centralAngle)
    end

    # @param value [Float]
    # @return [void]
    def central_angle=(value)
      js_set(:centralAngle, value)
    end

    # @return [Float, nil]
    def aspect_ratio
      js_float(:aspectRatio)
    end

    # @param value [Float]
    # @return [void]
    def aspect_ratio=(value)
      js_set(:aspectRatio, value)
    end
  end
end
