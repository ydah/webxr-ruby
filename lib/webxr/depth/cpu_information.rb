# frozen_string_literal: true

module WebXR
  module Depth
    # XRCPUDepthInformation - CPU-readable depth data
    class CPUInformation < Information
      # Get the raw depth data buffer.
      # @return [JS::Object]
      def data
        js_prop(:data)
      end

      # Get depth in meters at normalized view coordinates.
      # @param x [Float]
      # @param y [Float]
      # @return [Float]
      def depth_in_meters(x, y)
        js_call(:getDepthInMeters, x, y).to_f
      end
      alias get_depth_in_meters depth_in_meters
    end
  end
end
