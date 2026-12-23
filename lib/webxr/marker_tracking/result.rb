# frozen_string_literal: true

module WebXR
  module MarkerTracking
    # XRMarkerTrackingResult - State of a tracked marker in a frame.
    class Result < JSWrapper
      # @return [Marker]
      def marker
        Marker.new(js_prop(:marker))
      end

      # @return [String, nil] "tracked" or "emulated"
      def tracking_state
        js_string(:trackingState)
      end
    end
  end
end
