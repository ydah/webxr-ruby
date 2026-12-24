# frozen_string_literal: true

module WebXR
  module Helpers
    # InputHelper - Simplifies XR input handling
    class InputHelper
      # @return [Session] The XR session
      attr_reader :session

      # @return [ReferenceSpace] The reference space, which can be replaced to move the user
      attr_accessor :reference_space

      # @param session [Session] The XR session
      # @param reference_space [ReferenceSpace] The reference space for pose calculations
      def initialize(session, reference_space)
        @session = session
        @reference_space = reference_space
        @pressed_buttons = {}
      end

      # Register a callback for select events
      # @yield [InputSource, InputSourceEvent, (Pose, nil)] Called on select. The pose is nil while tracking is lost
      # @return [Proc, nil] The handler, to be passed to Session#off
      def on_select(&block)
        on_input(:select, block)
      end

      # Register a callback for squeeze events
      # @yield [InputSource, InputSourceEvent, (Pose, nil)] Called on squeeze. The pose is nil while tracking is lost
      # @return [Proc, nil] The handler, to be passed to Session#off
      def on_squeeze(&block)
        on_input(:squeeze, block)
      end

      # Iterate over each controller (tracked pointers)
      # @yield [InputSource] Each controller input source
      # @return [void]
      def each_controller(&block)
        @session.input_sources.each do |source|
          next unless source.tracked_pointer?

          block.call(source)
        end
      end

      # Get the left controller
      # @return [InputSource, nil]
      def left_controller
        @session.input_sources.left
      end

      # Get the right controller
      # @return [InputSource, nil]
      def right_controller
        @session.input_sources.right
      end

      # Get the primary controller (first available)
      # @return [InputSource, nil]
      def primary_controller
        left_controller || right_controller || @session.input_sources[0]
      end

      # Get the pose of an input source
      # @param source [InputSource] The input source
      # @param frame [Frame] The current frame
      # @return [Pose, nil]
      def pose_for(source, frame)
        frame.pose(source.target_ray_space, @reference_space)
      end

      # Get the grip pose of an input source
      # @param source [InputSource] The input source
      # @param frame [Frame] The current frame
      # @return [Pose, nil]
      def grip_pose_for(source, frame)
        grip = source.grip_space
        return nil if grip.nil?

        frame.pose(grip, @reference_space)
      end

      # Get button state for a controller
      # @param source [InputSource] The input source
      # @return [Hash] Hash with button states
      def button_states(source)
        gamepad = source.gamepad
        return {} if gamepad.nil?

        thumbstick = button_state(gamepad.thumbstick)
        touchpad = button_state(gamepad.touchpad)
        {
          trigger: button_state(gamepad.trigger),
          squeeze: button_state(gamepad.squeeze),
          thumbstick: { x: gamepad.thumbstick_x, y: gamepad.thumbstick_y, **thumbstick.slice(:pressed, :touched) },
          touchpad: { x: gamepad.touchpad_x, y: gamepad.touchpad_y, **touchpad.slice(:pressed, :touched) }
        }
      end

      # Iterate over the buttons that were pressed since the previous call. Call it once per frame.
      # Buttons that are already held when their controller appears are skipped until they are pressed again.
      # @yield [InputSource, Integer] The controller and the index of the button in Gamepad#buttons
      # @return [void]
      def each_button_press
        previous = @pressed_buttons
        current = @session.input_sources.to_h { |source| [source, pressed_buttons(source)] }
        @pressed_buttons = current
        current.each do |source, indexes|
          (indexes - previous.fetch(source, indexes)).each { |index| yield source, index }
        end
        nil
      end

      # Check if a tracked hand is pinching its thumb and index finger
      # @param source [InputSource] The input source
      # @param frame [Frame] The current frame
      # @param threshold [Float] Maximum distance between the finger tips in meters
      # @return [Boolean]
      def pinching?(source, frame, threshold: 0.02)
        hand = source.hand
        return false unless hand

        tips = [hand.thumb_tip, hand.index_finger_tip].filter_map { |joint| frame.joint_pose(joint, @reference_space) }
        return false if tips.size < 2

        thumb, index = tips.map { |pose| pose.transform.position_array }
        Math.sqrt(thumb.zip(index).sum { |a, b| (a - b)**2 }) < threshold
      end

      private

      def on_input(event_type, block)
        return nil unless block

        @session.on(event_type) do |event|
          block.call(event.input_source, event, event.pose(@reference_space))
        end
      end

      def pressed_buttons(source)
        buttons = source.gamepad&.buttons || []
        buttons.each_index.select { |index| buttons[index].pressed? }
      end

      def button_state(button)
        { pressed: button&.pressed?, touched: button&.touched?, value: button&.value || 0.0 }
      end
    end
  end
end
