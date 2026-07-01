# frozen_string_literal: true

module WebXR
  module Lighting
    # XRLightProbe - Light estimation probe
    class Probe < JSWrapper
      # @param js_probe [JS::Object] The XRLightProbe JavaScript object
      def initialize(js_probe)
        super(js_probe)
        @reflection_change_callbacks = []
        @reflection_change_js_callback = nil
      end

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
        return nil unless block_given?

        @reflection_change_callbacks << block
        setup_reflection_change_listener if @reflection_change_callbacks.size == 1
        block
      end

      # Remove a reflectionchange callback.
      # @param callback [Proc, nil]
      # @return [void]
      def off_reflection_change(callback = nil)
        if callback
          @reflection_change_callbacks.delete(callback)
        else
          @reflection_change_callbacks.clear
        end

        teardown_reflection_change_listener if @reflection_change_callbacks.empty?
      end

      private

      def setup_reflection_change_listener
        callback = ->(event) { dispatch_reflection_change(event) }
        js_callback = JS.eval("(function(event) { return $callback.call(event); })")
        js_call(:addEventListener, "reflectionchange", js_callback)
        @reflection_change_js_callback = js_callback
      end

      def teardown_reflection_change_listener
        return if @reflection_change_js_callback.nil?

        js_call(:removeEventListener, "reflectionchange", @reflection_change_js_callback)
        @reflection_change_js_callback = nil
      end

      def dispatch_reflection_change(js_event)
        event = SessionEvent.new(js_event)
        @reflection_change_callbacks.each { |callback| callback.call(event) }
      end
    end
  end
end
