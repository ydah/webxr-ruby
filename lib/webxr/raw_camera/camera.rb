# frozen_string_literal: true

module WebXR
  module RawCamera
    # XRCamera - Raw camera access for AR views
    class Camera < JSWrapper
      # @param js_camera [JS::Object] The XRCamera JavaScript object
      def initialize(js_camera)
        super(js_camera)
      end

      # @return [Integer]
      def width
        js_int(:width) || 0
      end

      # @return [Integer]
      def height
        js_int(:height) || 0
      end
    end
  end
end
