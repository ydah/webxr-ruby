# frozen_string_literal: true

module WebXR
  module Hand
    # Pose of a hand joint copied to Ruby. Unlike JointPose it stays usable after the frame ends.
    JointData = Data.define(:name, :matrix, :radius) do
      # @return [Hash] Hash with :x, :y, :z keys
      def position
        { x: matrix[12], y: matrix[13], z: matrix[14] }
      end

      # @param other [JointData]
      # @return [Float] Distance between the joints in meters
      def distance_to(other)
        Math.sqrt((12..14).sum { |i| (matrix[i] - other.matrix[i])**2 })
      end
    end
  end
end
