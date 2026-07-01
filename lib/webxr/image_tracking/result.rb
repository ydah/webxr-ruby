# frozen_string_literal: true

module WebXR
  module ImageTracking
    # XRImageTrackingResult - Pose and state for a tracked image.
    class Result < JSWrapper
      # @return [Space, nil]
      def image_space
        js_space = js_prop(:imageSpace)
        return nil if js_space.nil?

        Space.new(js_space)
      end

      # @return [Integer, nil]
      def index
        js_int(:index)
      end

      # @return [String, nil]
      def tracking_state
        js_string(:trackingState)
      end

      # @return [Float, nil]
      def measured_width_in_meters
        js_float(:measuredWidthInMeters)
      end
    end
  end
end
