# frozen_string_literal: true

module WebXR
  module PlaneDetection
    # XRPlaneSet - Set-like collection of detected planes.
    class PlaneSet < JSSet
      private

      def wrap_item(js_plane)
        Plane.new(js_plane)
      end
    end
  end
end
