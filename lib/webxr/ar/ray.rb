# frozen_string_literal: true

module WebXR
  module AR
    # XRRay - Represents a ray in 3D space for hit testing
    class Ray < JSWrapper
      # Create a new ray
      # @param js_ray [JS::Object, nil] Existing JS ray to wrap
      # @param origin [Hash, nil] Origin point with :x, :y, :z, :w keys
      # @param direction [Hash, nil] Direction vector with :x, :y, :z keys, -Z by default
      # @param transform [RigidTransform, nil] Transform to take the origin and direction from
      def initialize(js_ray = nil, origin: nil, direction: nil, transform: nil)
        if js_ray
          super(js_ray)
        else
          js_args = transform ? [transform] : [to_js_object(origin || {}), to_js_object(direction || {})]
          super(js_new(:XRRay, *js_args))
        end
      end

      # Get the origin point of the ray
      # @return [Hash] Hash with :x, :y, :z, :w keys
      def origin
        js_point(:origin)
      end

      # Get the direction vector of the ray (normalized)
      # @return [Hash] Hash with :x, :y, :z, :w keys
      def direction
        js_point(:direction)
      end

      # Get the 4x4 transformation matrix
      # @return [Array<Float>] 16-element array in column-major order
      def matrix
        js_floats(:matrix)
      end

      # Get the origin as a 3-element array [x, y, z]
      # @return [Array<Float>]
      def origin_array
        o = origin
        [o[:x], o[:y], o[:z]]
      end

      # Get the direction as a 3-element array [x, y, z]
      # @return [Array<Float>]
      def direction_array
        d = direction
        [d[:x], d[:y], d[:z]]
      end

      # Get the point at a distance along the ray
      # @param distance [Float] Distance from the origin in meters
      # @return [Hash] Hash with :x, :y, :z keys
      def point_at(distance)
        o = origin
        d = direction
        { x: o[:x] + d[:x] * distance, y: o[:y] + d[:y] * distance, z: o[:z] + d[:z] * distance }
      end
    end
  end
end
