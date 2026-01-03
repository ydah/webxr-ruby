# frozen_string_literal: true

module WebXR
  # GamepadButton - Represents a button on a gamepad
  class GamepadButton < JSWrapper
    # @param js_button [JS::Object] The GamepadButton JavaScript object
    def initialize(js_button)
      super(js_button)
    end

    # Check if the button is currently pressed
    # @return [Boolean]
    def pressed?
      js_bool(:pressed)
    end

    # Check if the button is being touched (capacitive)
    # @return [Boolean]
    def touched?
      js_bool(:touched)
    end

    # Get the analog value of the button (0.0 to 1.0)
    # @return [Float]
    def value
      js_float(:value) || 0.0
    end

    # Check if the button value is above a threshold
    # @param threshold [Float] The threshold (0.0 to 1.0)
    # @return [Boolean]
    def active?(threshold: 0.5)
      value >= threshold
    end
  end
end
