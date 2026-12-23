# frozen_string_literal: true

module WebXR
  module Depth
    # XRDepthInformation - Base depth information for a view
    class Information < JSWrapper
      include ViewGeometry

      # @param js_information [JS::Object] The XRDepthInformation JavaScript object
      def initialize(js_information)
        super(js_information)
      end

      # Wrap a depth information object in the best matching Ruby class.
      # @param js_information [JS::Object]
      # @return [Information, CPUInformation, WebGLInformation, GPUInformation, nil]
      def self.wrap(js_information)
        return nil if js_information.nil?

        return CPUInformation.new(js_information) if Interop.presence(js_information[:data])
        # Only the WebGL variant has a texture type
        return WebGLInformation.new(js_information) if Interop.presence(js_information[:textureType])
        return GPUInformation.new(js_information) if Interop.presence(js_information[:texture])

        new(js_information)
      end

      # @return [Integer]
      def width
        js_int(:width) || 0
      end

      # @return [Integer]
      def height
        js_int(:height) || 0
      end

      # @return [RigidTransform, nil]
      def norm_depth_buffer_from_norm_view
        js_transform = js_prop(:normDepthBufferFromNormView)
        return nil if js_transform.nil?

        RigidTransform.new(js_transform)
      end

      # @return [Float]
      def raw_value_to_meters
        js_float(:rawValueToMeters) || 0.0
      end
    end
  end
end
