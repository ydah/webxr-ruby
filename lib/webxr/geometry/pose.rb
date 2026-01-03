# frozen_string_literal: true

module WebXR
  # XRPose - Represents the position and orientation of a tracked object
  class Pose < JSWrapper
    # @param js_pose [JS::Object] The XRPose JavaScript object
    def initialize(js_pose)
      super(js_pose)
    end

    # Get the rigid transform for this pose
    # @return [RigidTransform]
    def transform
      RigidTransform.new(js_prop(:transform))
    end

    # Check if the position is emulated (not directly tracked)
    # @return [Boolean]
    def emulated_position?
      js_bool(:emulatedPosition)
    end

    # Get the linear velocity in m/s
    # @return [Hash, nil] Hash with :x, :y, :z keys, or nil if not available
    def linear_velocity
      v = js_prop(:linearVelocity)
      return nil if v.nil?

      {
        x: v[:x].to_f,
        y: v[:y].to_f,
        z: v[:z].to_f
      }
    end

    # Get the angular velocity in rad/s
    # @return [Hash, nil] Hash with :x, :y, :z keys, or nil if not available
    def angular_velocity
      v = js_prop(:angularVelocity)
      return nil if v.nil?

      {
        x: v[:x].to_f,
        y: v[:y].to_f,
        z: v[:z].to_f
      }
    end
  end
end
