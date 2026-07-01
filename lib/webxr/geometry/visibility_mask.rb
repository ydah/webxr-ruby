# frozen_string_literal: true

module WebXR
  # XRVisibilityMask - Per-view visibility mask geometry
  class VisibilityMask < JSWrapper
    # @param js_mask [JS::Object] The XRVisibilityMask JavaScript object
    def initialize(js_mask)
      super(js_mask)
    end

    # @return [Array<Hash>]
    def vertices
      js_vertices = js_prop(:vertices)
      js_array_to_a(js_vertices).map do |point|
        {
          x: point[:x].to_f,
          y: point[:y].to_f,
          z: point[:z].to_f,
          w: point[:w].to_f
        }
      end
    end

    # @return [Array<Integer>]
    def indices
      js_array_to_a(js_prop(:indices)).map(&:to_i)
    end
  end
end
