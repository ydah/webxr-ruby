# frozen_string_literal: true

module WebXR
  module Hand
    # XRJointPose - Represents the pose of a hand joint
    # Includes radius information for collision detection
    class JointPose < Pose
      # @param js_joint_pose [JS::Object] The XRJointPose JavaScript object
      def initialize(js_joint_pose)
        super(js_joint_pose)
      end

      # Get the radius of the joint in meters
      # This can be used for collision detection or visualization
      # @return [Float]
      def radius
        js_float(:radius) || 0.0
      end

      # Get the diameter of the joint in meters
      # @return [Float]
      def diameter
        radius * 2
      end

      # Check if the joint pose is valid (has meaningful data)
      # @return [Boolean]
      def valid?
        radius > 0
      end
    end
  end
end
