# frozen_string_literal: true

module WebXR
  module PlaneDetection
    # XRPlane - A detected real-world plane.
    class Plane < JSWrapper
      # @return [Space, nil]
      def plane_space
        js_space = js_prop(:planeSpace)
        return nil if js_space.nil?

        Space.new(js_space)
      end

      # @return [Array<Hash>]
      def polygon
        js_array_to_a(js_prop(:polygon)).map { |point| point_to_hash(point) }
      end

      # @return [String, nil]
      def orientation
        js_string(:orientation)
      end

      # @return [Float, nil]
      def last_changed_time
        js_float(:lastChangedTime)
      end

      # @return [String, nil]
      def semantic_label
        js_string(:semanticLabel)
      end

      private

      def point_to_hash(point)
        {
          x: point[:x].to_f,
          y: point[:y].to_f,
          z: point[:z].to_f,
          w: point[:w].to_f
        }
      end
    end
  end
end
