# frozen_string_literal: true

module WebXR
  module MarkerTracking
    # XRMarker - A physical marker, such as a QR code, tracked during a session.
    # The same marker is equal across frames.
    class Marker < JSWrapper
      # @return [Space, nil]
      def marker_space
        js_space = js_prop(:markerSpace)
        js_space && Space.new(js_space)
      end

      # @return [String, nil] The decoded data, or nil if it is not available as a string
      def payload_string
        js_string(:payloadString)
      end

      # @return [Hash, nil] Physical size in meters with :width, :height keys
      def extent
        js_extent = js_prop(:extent)
        js_extent && { width: js_extent[:widthInMeters].to_f, height: js_extent[:heightInMeters].to_f }
      end
    end
  end
end
