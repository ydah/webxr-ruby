# frozen_string_literal: true

module WebXR
  module RealWorld
    # XRMesh - Detected real-world mesh geometry.
    class Mesh < JSWrapper
      # @return [Space, nil]
      def mesh_space
        js_space = js_prop(:meshSpace)
        return nil if js_space.nil?

        Space.new(js_space)
      end

      # @return [Array<Float>]
      def vertices
        js_array_to_a(js_prop(:vertices)).map(&:to_f)
      end

      # @return [Array<Integer>]
      def indices
        js_array_to_a(js_prop(:indices)).map(&:to_i)
      end

      # @return [Float, nil]
      def last_changed_time
        js_float(:lastChangedTime)
      end

      # @return [String, nil]
      def semantic_label
        js_string(:semanticLabel)
      end
    end
  end
end
