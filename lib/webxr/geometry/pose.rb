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
      @transform ||= RigidTransform.new(js_prop(:transform))
    end

    # Get the position
    # @return [Hash] Hash with :x, :y, :z, :w keys
    def position
      transform.position
    end

    # Get the orientation quaternion
    # @return [Hash] Hash with :x, :y, :z, :w keys
    def orientation
      transform.orientation
    end

    # Get the 4x4 transformation matrix
    # @return [Array<Float>] 16-element array in column-major order
    def matrix
      transform.matrix
    end

    # Check if the position is emulated (not directly tracked)
    # @return [Boolean]
    def emulated_position?
      js_bool(:emulatedPosition)
    end

    # Get the linear velocity in m/s
    # @return [Hash, nil] Hash with :x, :y, :z keys, or nil if not available
    def linear_velocity
      js_point(:linearVelocity)&.slice(:x, :y, :z)
    end

    # Get the angular velocity in rad/s
    # @return [Hash, nil] Hash with :x, :y, :z keys, or nil if not available
    def angular_velocity
      js_point(:angularVelocity)&.slice(:x, :y, :z)
    end
  end
end
