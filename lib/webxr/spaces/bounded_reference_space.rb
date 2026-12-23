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
        point_to_hash(js_point)
      end
    end
  end
end
