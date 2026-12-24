# frozen_string_literal: true

module WebXR
  # XRInputSourceEvent - Event for input source actions (select, squeeze)
  class InputSourceEvent < SessionEvent
    # Get the input source that triggered this event
    # @return [InputSource]
    def input_source
      @input_source ||= InputSource.new(js_prop(:inputSource))
    end

    # Get the session associated with this event
    # @return [Session]
    def session
      frame.session
    end

    # Get the frame at the time of the event. It provides poses and hit test results, but not the
    # viewer pose, depth information or light estimate, which need a frame of Session#each_frame.
    # @return [Frame]
    def frame
      @frame ||= Frame.new(js_prop(:frame), @session, animation_frame: false).tap { |frame| frame.mark_inactive! if @handled }
    end

    # Mark the frame as inactive (called after the handler completes or waits)
    # @api private
    def mark_inactive!
      @handled = true
      @frame&.mark_inactive!
    end

    # Convenience method to get the handedness
    # @return [String] "none", "left", or "right"
    def handedness
      input_source.handedness
    end

    # Check if this event is from the left controller
    # @return [Boolean]
    def left?
      input_source.left?
    end

    # Check if this event is from the right controller
    # @return [Boolean]
    def right?
      input_source.right?
    end

    # Get the pose of the input source at the time of the event
    # @param reference_space [ReferenceSpace] The reference space
    # @return [Pose, nil]
    def pose(reference_space)
      frame.pose(input_source.target_ray_space, reference_space)
    end

    # Get the grip pose of the input source at the time of the event
    # @param reference_space [ReferenceSpace] The reference space
    # @return [Pose, nil]
    def grip_pose(reference_space)
      grip = input_source.grip_space
      return nil if grip.nil?

      frame.pose(grip, reference_space)
    end
  end
end
