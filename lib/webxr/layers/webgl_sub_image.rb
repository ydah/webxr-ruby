# frozen_string_literal: true

module WebXR
  # XRWebGLSubImage - Represents a sub-image of a WebGL layer
  class WebGLSubImage < SubImage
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

    # Get the color texture width
    # @return [Integer]
    def color_texture_width
      js_int(:colorTextureWidth) || js_int(:textureWidth) || 0
    end

    # Get the color texture height
    # @return [Integer]
    def color_texture_height
      js_int(:colorTextureHeight) || js_int(:textureHeight) || 0
    end
    alias texture_width color_texture_width
    alias texture_height color_texture_height

    # Get the depth/stencil texture width.
    # @return [Integer, nil]
    def depth_stencil_texture_width
      js_int(:depthStencilTextureWidth)
    end

    # Get the depth/stencil texture height.
    # @return [Integer, nil]
    def depth_stencil_texture_height
      js_int(:depthStencilTextureHeight)
    end

    # Motion vector attachments use the depth/stencil attachment size.
    # @return [Integer, nil]
    def motion_vector_texture_width
      depth_stencil_texture_width
    end

    # Motion vector attachments use the depth/stencil attachment size.
    # @return [Integer, nil]
    def motion_vector_texture_height
      depth_stencil_texture_height
    end

    # Get the texture size as a hash
    # @return [Hash] Hash with :width, :height keys
    def texture_size
      { width: texture_width, height: texture_height }
    end
  end
end
