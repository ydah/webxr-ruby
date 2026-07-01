# frozen_string_literal: true

module WebXR
  module DOM
    # XRDOMOverlayEvent - DOM overlay interaction event
    class OverlayEvent < JSWrapper
      # @param js_event [JS::Object] The XRDOMOverlayEvent JavaScript object
      def initialize(js_event)
        super(js_event)
      end

      # @return [String, nil]
      def type
        js_string(:type)
      end

      # @return [InputSource, nil]
      def input_source
        js_source = js_prop(:inputSource)
        return nil if js_source.nil?

        InputSource.new(js_source)
      end

      # Prevent the event's default action.
      # @return [void]
      def prevent_default
        js_call(:preventDefault)
      end
    end
  end
end
