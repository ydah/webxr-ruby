# frozen_string_literal: true

module WebXR
  module DOM
    # XRDOMOverlayState - DOM overlay state for a session
    class OverlayState < JSWrapper
      # @param js_state [JS::Object] The XRDOMOverlayState JavaScript object
      def initialize(js_state)
        super(js_state)
      end

      # Get the DOM overlay type.
      # @return [String, nil]
      def type
        js_string(:type)
      end
    end
  end
end
