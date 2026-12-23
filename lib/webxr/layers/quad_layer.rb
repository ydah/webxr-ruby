# frozen_string_literal: true

module WebXR
  # XRQuadLayer - Rectangular composition layer
  class QuadLayer < CompositionLayer
    # @return [Space, nil]
    def space
      wrap_space(js_prop(:space))
    end

    # @param value [Space]
    # @return [void]
    def space=(value)
      js_set(:space, value.js)
    end

    # @return [RigidTransform, nil]
    def transform
      wrap_transform(js_prop(:transform))
    end

    # @param value [RigidTransform]
    # @return [void]
    def transform=(value)
      js_set(:transform, value.js)
    end

    # @return [Float, nil]
    def width
      js_float(:width)
    end

    # @param value [Float]
    # @return [void]
    def width=(value)
      js_set(:width, value)
    end

    # @return [Float, nil]
    def height
      js_float(:height)
    end

    # @param value [Float]
    # @return [void]
    def height=(value)
      js_set(:height, value)
    end

    private

    def wrap_space(js_space)
      return nil if js_space.nil?

      Space.new(js_space)
    end

    def wrap_transform(js_transform)
      return nil if js_transform.nil?

      RigidTransform.new(js_transform)
    end
  end
end
