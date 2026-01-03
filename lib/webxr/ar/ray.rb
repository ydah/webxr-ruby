# frozen_string_literal: true

module WebXR
  module AR
    # XRRay - Represents a ray in 3D space for hit testing
    class Ray < JSWrapper
      # Create a new ray
      # @param js_ray [JS::Object, nil] Existing JS ray to wrap
      # @param origin [Hash, nil] Origin point with :x, :y, :z, :w keys
      # @param direction [Hash, nil] Direction vector with :x, :y, :z, :w keys
      # @param transform [RigidTransform, nil] Transform to apply
      def initialize(js_ray = nil, origin: nil, direction: nil, transform: nil)
        if js_ray
          super(js_ray)
        else
          js_origin = origin ? create_dom_point(origin) : nil
          js_direction = direction ? create_dom_point(direction) : nil

          if transform
            js_obj = JS.global[:XRRay].new(transform.js)
          elsif js_origin && js_direction
            js_obj = JS.global[:XRRay].new(js_origin, js_direction)
          elsif js_origin
            js_obj = JS.global[:XRRay].new(js_origin)
          else
            js_obj = JS.global[:XRRay].new
          end

          super(js_obj)
        end
      end

      # Get the origin point of the ray
      # @return [Hash] Hash with :x, :y, :z, :w keys
      def origin
        o = js_prop(:origin)
        {
          x: o[:x].to_f,
          y: o[:y].to_f,
          z: o[:z].to_f,
          w: o[:w].to_f
        }
      end

      # Get the direction vector of the ray (normalized)
      # @return [Hash] Hash with :x, :y, :z, :w keys
      def direction
        d = js_prop(:direction)
        {
          x: d[:x].to_f,
          y: d[:y].to_f,
          z: d[:z].to_f,
          w: d[:w].to_f
        }
      end

      # Get the 4x4 transformation matrix
      # @return [Array<Float>] 16-element array in column-major order
      def matrix
        js_matrix = js_prop(:matrix)
        js_array_to_a(js_matrix).map(&:to_f)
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

      private

      def create_dom_point(hash)
        JS.global[:DOMPointReadOnly].new(
          hash[:x] || 0,
          hash[:y] || 0,
          hash[:z] || (hash.key?(:z) ? hash[:z] : -1), # Default direction is -Z
          hash[:w] || 1
        )
      end
    end
  end
end
