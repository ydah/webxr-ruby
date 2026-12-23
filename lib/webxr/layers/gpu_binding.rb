# frozen_string_literal: true

module WebXR
  # XRGPUBinding - WebGPU-backed WebXR layer binding.
  #
  # Options are the members of the init dictionaries of the specification in snake_case. All layers but
  # projection layers need space, color_format, view_pixel_width and view_pixel_height, and accept
  # depth_stencil_format, texture_usage (RENDER_ATTACHMENT), mip_levels (1), layout ("mono") and
  # is_static (false). Defaults are in parentheses.
  class GPUBinding < JSWrapper
    # @param session [Session]
    # @param device [JS::Object] GPUDevice
    def initialize(session, device)
      super(js_new(:XRGPUBinding, session, device))
      @session = session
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

    # @param options [Hash] color_format, which is required, depth_stencil_format,
    #   texture_usage (RENDER_ATTACHMENT) and scale_factor (1.0)
    # @return [ProjectionLayer]
    def create_projection_layer(**options)
      ProjectionLayer.new(js_call(:createProjectionLayer, to_js_object(options)), @session)
    end

    # @param options [Hash] The common options, and transform, width (1.0) and height (1.0) in meters
    # @return [QuadLayer]
    def create_quad_layer(**options)
      QuadLayer.new(js_call(:createQuadLayer, to_js_object(options)), @session)
    end

    # @param options [Hash] The common options, and transform, radius (2.0) in meters,
    #   central_angle (0.78539) in radians and aspect_ratio (2.0)
    # @return [CylinderLayer]
    def create_cylinder_layer(**options)
      CylinderLayer.new(js_call(:createCylinderLayer, to_js_object(options)), @session)
    end

    # @param options [Hash] The common options, and transform, radius (0, infinitely far away) in meters,
    #   and central_horizontal_angle (6.28318), upper_vertical_angle (1.570795) and
    #   lower_vertical_angle (-1.570795) in radians
    # @return [EquirectLayer]
    def create_equirect_layer(**options)
      EquirectLayer.new(js_call(:createEquirectLayer, to_js_object(options)), @session)
    end

    # @param options [Hash] The common options, and orientation
    # @return [CubeLayer]
    def create_cube_layer(**options)
      CubeLayer.new(js_call(:createCubeLayer, to_js_object(options)), @session)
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
