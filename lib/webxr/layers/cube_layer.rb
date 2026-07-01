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
      @js[:space] = value.js
    end

    # @return [Hash, nil]
    def orientation
      point = js_prop(:orientation)
      return nil if point.nil?

      {
        x: point[:x].to_f,
        y: point[:y].to_f,
        z: point[:z].to_f,
        w: point[:w].to_f
      }
    end

    # @param value [Hash]
    # @return [void]
    def orientation=(value)
      @js[:orientation] = create_dom_point(value)
    end
  end
end
