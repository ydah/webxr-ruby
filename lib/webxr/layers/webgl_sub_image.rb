# frozen_string_literal: true

module WebXR
  # XRWebGLSubImage - Represents a sub-image of a WebGL layer
  class WebGLSubImage < JSWrapper
    # @param js_subimage [JS::Object] The XRWebGLSubImage JavaScript object
    def initialize(js_subimage)
      super(js_subimage)
    end

    # Get the color texture
    # @return [JS::Object] WebGL texture
    def color_texture
      js_prop(:colorTexture)
    end

    # Get the depth/stencil texture
    # @return [JS::Object, nil] WebGL texture or nil
    def depth_stencil_texture
      js_prop(:depthStencilTexture)
    end

    # Get the motion vector texture
    # @return [JS::Object, nil] WebGL texture or nil
    def motion_vector_texture
      js_prop(:motionVectorTexture)
    end

    # Get the image index (for texture arrays)
    # @return [Integer, nil]
    def image_index
      js_int(:imageIndex)
    end

    # Get the texture width
    # @return [Integer]
    def texture_width
      js_int(:textureWidth) || 0
    end

    # Get the texture height
    # @return [Integer]
    def texture_height
      js_int(:textureHeight) || 0
    end

    # Get the viewport for this sub-image
    # @return [Viewport]
    def viewport
      Viewport.new(js_prop(:viewport))
    end

    # Get the texture size as a hash
    # @return [Hash] Hash with :width, :height keys
    def texture_size
      { width: texture_width, height: texture_height }
    end
  end
end
