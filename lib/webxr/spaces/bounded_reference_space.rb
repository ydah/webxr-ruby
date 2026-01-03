# frozen_string_literal: true

module WebXR
  # XRBoundedReferenceSpace - A reference space with defined boundaries
  # Used for room-scale VR where the user has defined play area boundaries
  class BoundedReferenceSpace < ReferenceSpace
    # @param js_bounded_space [JS::Object] The XRBoundedReferenceSpace JavaScript object
    def initialize(js_bounded_space)
      super(js_bounded_space)
    end

    # Get the space type
    # @return [String]
    def type
      "bounded-reference-space"
    end

    # Get the boundary polygon vertices
    # The points define the floor-level boundary polygon
    # @return [Array<Hash>] Array of points with :x, :y, :z, :w keys
    def bounds_geometry
      js_bounds = js_prop(:boundsGeometry)
      return [] if js_bounds.nil?

      js_array_to_a(js_bounds).map do |js_point|
        {
          x: js_point[:x].to_f,
          y: js_point[:y].to_f,
          z: js_point[:z].to_f,
          w: js_point[:w].to_f
        }
      end
    end

    # Create a new bounded reference space with an offset transform
    # @param origin_offset [RigidTransform] The offset transform
    # @return [BoundedReferenceSpace]
    def with_origin_offset(origin_offset)
      js_space = js_call(:getOffsetReferenceSpace, origin_offset.js)
      BoundedReferenceSpace.new(js_space)
    end
  end
end
