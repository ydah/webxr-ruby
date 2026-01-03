# frozen_string_literal: true

module WebXR
  module Helpers
    # InputHelper - Simplifies XR input handling
    class InputHelper
      # @return [Session] The XR session
      attr_reader :session

      # @return [ReferenceSpace] The reference space
      attr_reader :reference_space

      # @param session [Session] The XR session
      # @param reference_space [ReferenceSpace] The reference space for pose calculations
      def initialize(session, reference_space)
        @session = session
        @reference_space = reference_space
        @select_callbacks = []
        @squeeze_callbacks = []
      end

      # Register a callback for select events
      # @yield [InputSource, InputSourceEvent, Pose] Called on select
      # @return [void]
      def on_select(&block)
        return unless block_given?

        @select_callbacks << block
        setup_select_listener if @select_callbacks.size == 1
      end

      # Register a callback for squeeze events
      # @yield [InputSource, InputSourceEvent, Pose] Called on squeeze
      # @return [void]
      def on_squeeze(&block)
        return unless block_given?

        @squeeze_callbacks << block
        setup_squeeze_listener if @squeeze_callbacks.size == 1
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
        left_controller || right_controller || @session.input_sources.first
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

        {
          trigger: {
            pressed: gamepad.trigger&.pressed?,
            touched: gamepad.trigger&.touched?,
            value: gamepad.trigger&.value || 0.0
          },
          squeeze: {
            pressed: gamepad.squeeze&.pressed?,
            touched: gamepad.squeeze&.touched?,
            value: gamepad.squeeze&.value || 0.0
          },
          thumbstick: {
            x: gamepad.thumbstick_x,
            y: gamepad.thumbstick_y,
            pressed: gamepad.thumbstick&.pressed?,
            touched: gamepad.thumbstick&.touched?
          },
          touchpad: {
            x: gamepad.touchpad_x,
            y: gamepad.touchpad_y,
            pressed: gamepad.touchpad&.pressed?,
            touched: gamepad.touchpad&.touched?
          }
        }
      end

      private

      def setup_select_listener
        @session.on(:select) do |event|
          source = event.input_source
          pose = event.pose(@reference_space)
          @select_callbacks.each { |cb| cb.call(source, event, pose) }
        end
      end

      def setup_squeeze_listener
        @session.on(:squeeze) do |event|
          source = event.input_source
          pose = event.pose(@reference_space)
          @squeeze_callbacks.each { |cb| cb.call(source, event, pose) }
        end
      end
    end
  end
end
