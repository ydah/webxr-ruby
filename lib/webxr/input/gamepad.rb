# frozen_string_literal: true

module WebXR
  # Gamepad - Represents a gamepad connected to an XR input source
  class Gamepad < JSWrapper
    # @param js_gamepad [JS::Object] The Gamepad JavaScript object
    def initialize(js_gamepad)
      super(js_gamepad)
    end

    # Get the gamepad identifier
    # @return [String]
    def id
      js_string(:id) || ""
    end

    # Get the gamepad index
    # @return [Integer]
    def index
      js_int(:index) || -1
    end

    # Check if the gamepad is connected
    # @return [Boolean]
    def connected?
      js_bool(:connected)
    end

    # Get the button/axis mapping type
    # @return [String]
    def mapping
      js_string(:mapping) || ""
    end

    # Get all axis values
    # @return [Array<Float>]
    def axes
      js_axes = js_prop(:axes)
      return [] if js_axes.nil?

      js_array_to_a(js_axes).map(&:to_f)
    end

    # Get all buttons
    # @return [Array<GamepadButton>]
    def buttons
      js_buttons = js_prop(:buttons)
      return [] if js_buttons.nil?

      js_array_to_a(js_buttons).map { |b| GamepadButton.new(b) }
    end

    # Get the primary vibration actuator.
    # @return [HapticActuator, nil]
    def vibration_actuator
      js_actuator = js_prop(:vibrationActuator)
      return nil if js_actuator.nil?

      HapticActuator.new(js_actuator)
    end

    # Get all haptic actuators exposed by the gamepad.
    # @return [Array<HapticActuator>]
    def haptic_actuators
      js_actuators = js_prop(:hapticActuators)
      return [] if js_actuators.nil?

      js_array_to_a(js_actuators).map { |actuator| HapticActuator.new(actuator) }
    end

    # Get a specific axis value
    # @param index [Integer] The axis index
    # @return [Float]
    def axis(index)
      js_axes = js_prop(:axes)
      value = js_axes && Interop.presence(js_axes[index])
      value.to_f
    end

    # Get a specific button
    # @param index [Integer] The button index
    # @return [GamepadButton, nil]
    def button(index)
      js_buttons = js_prop(:buttons)
      js_button = js_buttons && Interop.presence(js_buttons[index])
      js_button && GamepadButton.new(js_button)
    end

    # Get the thumbstick X axis (typically axis 2)
    # @return [Float]
    def thumbstick_x
      axis(2)
    end

    # Get the thumbstick Y axis (typically axis 3)
    # @return [Float]
    def thumbstick_y
      axis(3)
    end

    # Get the touchpad X axis (typically axis 0)
    # @return [Float]
    def touchpad_x
      axis(0)
    end

    # Get the touchpad Y axis (typically axis 1)
    # @return [Float]
    def touchpad_y
      axis(1)
    end

    # Get the trigger button (typically button 0)
    # @return [GamepadButton, nil]
    def trigger
      button(0)
    end

    # Get the squeeze/grip button (typically button 1)
    # @return [GamepadButton, nil]
    def squeeze
      button(1)
    end

    # Get the touchpad button (typically button 2)
    # @return [GamepadButton, nil]
    def touchpad
      button(2)
    end

    # Get the thumbstick button (typically button 3)
    # @return [GamepadButton, nil]
    def thumbstick
      button(3)
    end
  end
end
