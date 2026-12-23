# frozen_string_literal: true

module WebXR
  module Lighting
    # XRLightProbe - Light estimation probe
    class Probe < JSWrapper
      include EventTarget

      # @return [String, nil]
      def reflection_format
        js_string(:reflectionFormat)
      end

      # @return [Space, nil]
      def probe_space
        js_space = js_prop(:probeSpace)
        return nil if js_space.nil?

        Space.new(js_space)
      end

      # Register a callback for reflectionchange events.
      # @yield [SessionEvent]
      # @return [Proc, nil]
      def on_reflection_change(&block)
        add_listener("reflectionchange", block) { |js_event| SessionEvent.new(js_event) }
      end

      # Remove a reflectionchange callback.
      # @param callback [Proc, nil]
      # @return [void]
      def off_reflection_change(callback = nil)
        remove_listener("reflectionchange", callback)
      end
    end
  end
end
