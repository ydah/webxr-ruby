# frozen_string_literal: true

module WebXR
  module Depth
    # XRDepthInformation - Base depth information for a view
    class Information < JSWrapper
      # @param js_information [JS::Object] The XRDepthInformation JavaScript object
      def initialize(js_information)
        super(js_information)
      end

      # Wrap a depth information object in the best matching Ruby class.
      # @param js_information [JS::Object]
      # @return [Information, CPUInformation, WebGLInformation, nil]
      def self.wrap(js_information)
        return nil if js_information.nil?

        return CPUInformation.new(js_information) unless js_information[:data].nil?
        return WebGLInformation.new(js_information) unless js_information[:texture].nil?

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
