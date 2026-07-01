# frozen_string_literal: true

module WebXR
  # XRGPUSubImage - WebGPU sub-image for a composition layer.
  class GPUSubImage < SubImage
    # @return [JS::Object]
    def color_texture
      js_prop(:colorTexture)
    end

    # @return [JS::Object, nil]
    def depth_stencil_texture
      js_prop(:depthStencilTexture)
    end

    # @return [JS::Object, nil]
    def motion_vector_texture
      js_prop(:motionVectorTexture)
    end

    # @return [JS::Object]
    def view_descriptor
      js_call(:getViewDescriptor)
    end
    alias get_view_descriptor view_descriptor
  end
end
