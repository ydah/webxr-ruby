# frozen_string_literal: true

module WebXR
  module Depth
    # XRGPUDepthInformation - WebGPU texture depth data
    class GPUInformation < Information
      # Get the WebGPU depth texture.
      # @return [JS::Object]
      def texture
        js_prop(:texture)
      end

      # Get the descriptor for creating a view of the texture.
      # @return [JS::Object]
      def view_descriptor
        js_call(:getViewDescriptor)
      end
    end
  end
end
