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
    end
  end
end
