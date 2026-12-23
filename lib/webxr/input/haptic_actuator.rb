# frozen_string_literal: true

module WebXR
  # GamepadHapticActuator - Haptic feedback actuator on a gamepad.
  class HapticActuator < JSWrapper
    # @return [String, nil]
    def type
      js_string(:type)
    end

    # Play a predefined haptic effect.
    # @param effect_type [String]
    # @param params [Hash]
    # @return [Object]
    def play_effect(effect_type, params = {})
      js_await(js_call(:playEffect, effect_type, to_js_object(params)))
    end

    # Pulse the actuator if supported.
    # @param value [Float] Strength from 0.0 to 1.0
    # @param duration [Float] Duration in milliseconds
    # @param wait [Boolean] Whether to wait until the pulse has ended. Pass false while handling a frame,
    #   which cannot be used anymore after waiting
    # @return [Object, nil] nil if it does not wait
    def pulse(value, duration, wait: true)
      promise = js_call(:pulse, value, duration)
      js_await(promise) if wait
    end

    # Reset any active haptic effect.
    # @return [Object]
    def reset
      js_await(js_call(:reset))
    end

    # Play PCM audio data as haptic feedback.
    # @param sound [JS::Object]
    # @return [Boolean]
    def play_pcm(sound)
      js_await(js_call(:playPCM, sound)) == true
    end
  end
end
