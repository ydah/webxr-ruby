# frozen_string_literal: true

module WebXR
  module Hand
    # XRJointSpace - Represents a joint's coordinate space
    # Each joint has its own space that can be used for pose calculations
    class JointSpace < Space
      # @param js_joint_space [JS::Object] The XRJointSpace JavaScript object
      def initialize(js_joint_space)
        super(js_joint_space)
      end

      # Get the joint name
      # @return [String]
      def joint_name
        js_string(:jointName) || ""
      end

      # Get the space type
      # @return [String]
      def type
        "joint-space"
      end

      # Check if this is a wrist joint
      # @return [Boolean]
      def wrist?
        joint_name == "wrist"
      end

      # Check if this is a thumb joint
      # @return [Boolean]
      def thumb?
        joint_name.start_with?("thumb")
      end

      # Check if this is an index finger joint
      # @return [Boolean]
      def index_finger?
        joint_name.start_with?("index-finger")
      end

      # Check if this is a middle finger joint
      # @return [Boolean]
      def middle_finger?
        joint_name.start_with?("middle-finger")
      end

      # Check if this is a ring finger joint
      # @return [Boolean]
      def ring_finger?
        joint_name.start_with?("ring-finger")
      end

      # Check if this is a pinky finger joint
      # @return [Boolean]
      def pinky_finger?
        joint_name.start_with?("pinky-finger")
      end

      # Check if this is a finger tip
      # @return [Boolean]
      def tip?
        joint_name.end_with?("-tip")
      end

      # Check if this is a metacarpal joint
      # @return [Boolean]
      def metacarpal?
        joint_name.end_with?("-metacarpal")
      end
    end
  end
end
