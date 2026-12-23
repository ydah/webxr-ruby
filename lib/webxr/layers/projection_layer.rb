# frozen_string_literal: true

module WebXR
  # XRProjectionLayer - Projection layer for stereo XR rendering
  class ProjectionLayer < CompositionLayer
    # @return [Integer]
    def texture_width
      js_int(:textureWidth) || 0
    end

    # @return [Integer]
    def texture_height
      js_int(:textureHeight) || 0
    end

    # @return [Integer]
    def texture_array_length
      js_int(:textureArrayLength) || 0
    end

    # @return [Boolean]
    def ignore_depth_values?
      js_bool(:ignoreDepthValues)
    end

    # @return [RigidTransform, nil]
    def delta_pose
      js_transform = js_prop(:deltaPose)
      return nil if js_transform.nil?

      RigidTransform.new(js_transform)
    end

    # @param value [RigidTransform, nil]
    # @return [void]
    def delta_pose=(value)
      js_set(:deltaPose, value&.js)
    end

    # @return [Hash]
    def texture_size
      { width: texture_width, height: texture_height }
    end
  end
end
