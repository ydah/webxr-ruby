# frozen_string_literal: true

module WebXR
  # XRCubeLayer - Cube map composition layer
  class CubeLayer < CompositionLayer
    # @return [Space, nil]
    def space
      js_space = js_prop(:space)
      return nil if js_space.nil?

      Space.new(js_space)
    end

    # @param value [Space]
    # @return [void]
    def space=(value)
      js_set(:space, value.js)
    end

    # @return [Hash, nil]
    def orientation
      js_point(:orientation)
    end

    # @param value [Hash]
    # @return [void]
    def orientation=(value)
      js_set(:orientation, create_dom_point(value))
    end
  end
end
