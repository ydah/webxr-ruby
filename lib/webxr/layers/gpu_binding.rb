# frozen_string_literal: true

module WebXR
  # XRGPUBinding - WebGPU-backed WebXR layer binding.
  class GPUBinding < JSWrapper
    # @param session [Session]
    # @param device [JS::Object] GPUDevice
    def initialize(session, device)
      super(js_new(:XRGPUBinding, session, device))
      @device = device
    end

    # @return [Float]
    def native_projection_scale_factor
      js_float(:nativeProjectionScaleFactor) || 1.0
    end

    # @return [Boolean]
    def uses_depth_values?
      js_bool(:usesDepthValues)
    end

    # @return [ProjectionLayer]
    def create_projection_layer(**options)
      ProjectionLayer.new(js_call(:createProjectionLayer, to_js_object(options)))
    end

    # @return [QuadLayer]
    def create_quad_layer(**options)
      QuadLayer.new(js_call(:createQuadLayer, to_js_object(options)))
    end

    # @return [CylinderLayer]
    def create_cylinder_layer(**options)
      CylinderLayer.new(js_call(:createCylinderLayer, to_js_object(options)))
    end

    # @return [EquirectLayer]
    def create_equirect_layer(**options)
      EquirectLayer.new(js_call(:createEquirectLayer, to_js_object(options)))
    end

    # @return [CubeLayer]
    def create_cube_layer(**options)
      CubeLayer.new(js_call(:createCubeLayer, to_js_object(options)))
    end

    # @return [GPUSubImage]
    def sub_image(layer, frame, eye = Eye::NONE)
      GPUSubImage.new(js_call(:getSubImage, layer.js, frame.js, eye))
    end

    # @return [GPUSubImage]
    def view_sub_image(layer, view)
      GPUSubImage.new(js_call(:getViewSubImage, layer.js, view.js))
    end

    # Get depth information for a view
    # @param view [View] The XR view
    # @return [Depth::GPUInformation, nil]
    def depth_information(view)
      Depth::Information.wrap(js_call(:getDepthInformation, view))
    end

    # @return [String, nil]
    def preferred_color_format
      js_call(:getPreferredColorFormat)&.to_s
    end
    alias get_preferred_color_format preferred_color_format

  end
end
