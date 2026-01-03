# frozen_string_literal: true

module WebXR
  # XRViewport - Defines a rectangular region for rendering
  class Viewport < JSWrapper
    # @param js_viewport [JS::Object] The XRViewport JavaScript object
    def initialize(js_viewport)
      super(js_viewport)
    end

    # Get the X offset in pixels
    # @return [Integer]
    def x
      js_int(:x) || 0
    end

    # Get the Y offset in pixels
    # @return [Integer]
    def y
      js_int(:y) || 0
    end

    # Get the width in pixels
    # @return [Integer]
    def width
      js_int(:width) || 0
    end

    # Get the height in pixels
    # @return [Integer]
    def height
      js_int(:height) || 0
    end

    # Convert to a hash
    # @return [Hash] Hash with :x, :y, :width, :height keys
    def to_h
      { x: x, y: y, width: width, height: height }
    end

    # Convert to an array [x, y, width, height]
    # @return [Array<Integer>]
    def to_a
      [x, y, width, height]
    end

    # Calculate the aspect ratio
    # @return [Float]
    def aspect_ratio
      return 0.0 if height.zero?

      width.to_f / height.to_f
    end
  end
end
