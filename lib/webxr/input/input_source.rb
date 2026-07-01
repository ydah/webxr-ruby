# frozen_string_literal: true

module WebXR
  # XRInputSource - Represents an input device (controller, hand, etc.)
  class InputSource < JSWrapper
    # @param js_input_source [JS::Object] The XRInputSource JavaScript object
    def initialize(js_input_source)
      super(js_input_source)
    end

    # Get the handedness of the input source
    # @return [String] "none", "left", or "right"
    def handedness
      js_string(:handedness) || Handedness::NONE
    end

    # Get the target ray mode
    # @return [String] "gaze", "tracked-pointer", "screen", or "transient-pointer"
    def target_ray_mode
      js_string(:targetRayMode) || TargetRayMode::GAZE
    end

    # Get the target ray space (pointing direction)
    # @return [Space]
    def target_ray_space
      Space.new(js_prop(:targetRaySpace))
    end

    # Get the grip space (controller position/orientation)
    # @return [Space, nil] nil if no grip space is available
    def grip_space
      js_space = js_prop(:gripSpace)
      return nil if js_space.nil?

      Space.new(js_space)
    end

    # Get the input source profiles
    # @return [Array<String>]
    def profiles
      js_profiles = js_prop(:profiles)
      return [] if js_profiles.nil?

      js_array_to_a(js_profiles).map(&:to_s)
    end

    # Get the associated gamepad (if available)
    # @return [Gamepad, nil]
    def gamepad
      js_gamepad = js_prop(:gamepad)
      return nil if js_gamepad.nil?

      Gamepad.new(js_gamepad)
    end

    # Get the associated hand (if hand tracking is enabled)
    # @return [Hand::Hand, nil]
    def hand
      js_hand = js_prop(:hand)
      return nil if js_hand.nil?

      Hand::Hand.new(js_hand)
    end

    # Check whether this input source should be skipped by rendering.
    # @return [Boolean]
    def skip_rendering?
      js_bool(:skipRendering)
    end

    # Check if this is the left controller
    # @return [Boolean]
    def left?
      handedness == Handedness::LEFT
    end

    # Check if this is the right controller
    # @return [Boolean]
    def right?
      handedness == Handedness::RIGHT
    end

    # Check if this is a tracked pointer (controller)
    # @return [Boolean]
    def tracked_pointer?
      target_ray_mode == TargetRayMode::TRACKED_POINTER
    end

    # Check if this is a gaze input
    # @return [Boolean]
    def gaze?
      target_ray_mode == TargetRayMode::GAZE
    end

    # Check if this is a screen-based input
    # @return [Boolean]
    def screen?
      target_ray_mode == TargetRayMode::SCREEN
    end

    # Check if this is a transient pointer input.
    # @return [Boolean]
    def transient_pointer?
      target_ray_mode == TargetRayMode::TRANSIENT_POINTER
    end

    # Check if this input has hand tracking
    # @return [Boolean]
    def hand_tracking?
      !hand.nil?
    end
  end
end
