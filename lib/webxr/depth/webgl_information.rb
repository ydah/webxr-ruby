# frozen_string_literal: true

module WebXR
  module Depth
    # XRWebGLDepthInformation - GPU texture depth data
    class WebGLInformation < Information
      # Get the WebGL depth texture.
      # @return [JS::Object]
      def texture
        js_prop(:texture)
      end

      # Get the WebGL texture type.
      # @return [String, nil]
      def texture_type
        js_string(:textureType)
      end

      # Get the texture array image index if provided.
      # @return [Integer, nil]
      def image_index
        js_int(:imageIndex)
      end
    end
  end
end
