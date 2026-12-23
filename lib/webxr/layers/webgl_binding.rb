# frozen_string_literal: true

module WebXR
  # XRWebGLBinding - Provides advanced WebGL layer functionality
  #
  # Options are the members of the init dictionaries of the specification in snake_case. All layers but
  # projection layers need space, view_pixel_width and view_pixel_height, and accept texture_type ("texture"),
  # color_format (RGBA), depth_format, mip_levels (1), layout ("mono"), is_static (false) and
  # clear_on_access (true). Defaults are in parentheses.
  # @see https://www.w3.org/TR/webxrlayers-1/
  class WebGLBinding < JSWrapper
    # @param session [Session] The XR session
    # @param context [JS::Object] The WebGL2 rendering context
    def initialize(session, context)
      super(js_new(:XRWebGLBinding, session, context))
      @session = session
      @context = context
    end

    # Get the native projection scale factor
    # @return [Float]
    def native_projection_scale_factor
      js_float(:nativeProjectionScaleFactor) || 1.0
    end

    # Check if the compositor uses the depth values of projection layers
    # @return [Boolean]
    def uses_depth_values?
      js_bool(:usesDepthValues)
    end
    # @deprecated Misnamed. Use {#uses_depth_values?}.
    alias hdr_supported? uses_depth_values?

    # Create a projection layer.
    # @param options [Hash] texture_type ("texture"), color_format (RGBA), depth_format (DEPTH_COMPONENT),
    #   scale_factor (1.0) and clear_on_access (true)
    # @return [ProjectionLayer]
    def create_projection_layer(**options)
      ProjectionLayer.new(js_call(:createProjectionLayer, to_js_object(options)), @session)
    end

    # Create a quad layer.
    # @param options [Hash] The common options, and transform, width (1.0) and height (1.0) in meters
    # @return [QuadLayer]
    def create_quad_layer(**options)
      QuadLayer.new(js_call(:createQuadLayer, to_js_object(options)), @session)
    end

    # Create a cylinder layer.
    # @param options [Hash] The common options, and transform, radius (2.0) in meters,
    #   central_angle (0.78539) in radians and aspect_ratio (2.0)
    # @return [CylinderLayer]
    def create_cylinder_layer(**options)
      CylinderLayer.new(js_call(:createCylinderLayer, to_js_object(options)), @session)
    end

    # Create an equirectangular layer.
    # @param options [Hash] The common options, and transform, radius (0, infinitely far away) in meters,
    #   and central_horizontal_angle (6.28318), upper_vertical_angle (1.570795) and
    #   lower_vertical_angle (-1.570795) in radians
    # @return [EquirectLayer]
    def create_equirect_layer(**options)
      EquirectLayer.new(js_call(:createEquirectLayer, to_js_object(options)), @session)
    end

    # Create a cube layer.
    # @param options [Hash] The common options, and orientation
    # @return [CubeLayer]
    def create_cube_layer(**options)
      CubeLayer.new(js_call(:createCubeLayer, to_js_object(options)), @session)
    end

    # Get a sub-image for a layer
    # @param layer [Layer] The XR layer
    # @param frame [Frame] The current XR frame
    # @param eye [String] The eye ("left", "right", "none")
    # @return [WebGLSubImage]
    def sub_image(layer, frame, eye = Eye::NONE)
      js_subimage = js_call(:getSubImage, layer.js, frame.js, eye)
      WebGLSubImage.new(js_subimage)
    end

    # Get a sub-image for a specific view
    # @param layer [Layer] The XR layer
    # @param view [View] The XR view
    # @return [WebGLSubImage]
    def view_sub_image(layer, view)
      js_subimage = js_call(:getViewSubImage, layer.js, view.js)
      WebGLSubImage.new(js_subimage)
    end

    # Get the reflection cube map
    # @param light_probe [Lighting::Probe] The light probe
    # @return [JS::Object, nil] WebGL texture or nil
    def reflection_cube_map(light_probe)
      js_call(:getReflectionCubeMap, light_probe.js)
    end

    # Get the camera image for AR.
    # @param camera_or_view [RawCamera::Camera, View] The XRCamera or a view with a camera
    # @return [JS::Object, nil] WebGL texture or nil
    def camera_image(camera_or_view)
      camera = camera_or_view.respond_to?(:camera) ? camera_or_view.camera : camera_or_view
      return nil if camera.nil?

      js_call(:getCameraImage, camera.js)
    end

    # Get depth information for a view
    # @param view [View] The XR view
    # @return [Depth::WebGLInformation, nil]
    def depth_information(view)
      js_info = js_call(:getDepthInformation, view.js)
      return nil if js_info.nil?

      Depth::Information.wrap(js_info)
    end

    # Set fixed foveation for the currently bound texture.
    # @param target [Integer]
    # @param fixed_foveation [Float]
    # @return [void]
    def foveate_bound_texture(target, fixed_foveation)
      js_call(:foveateBoundTexture, target, fixed_foveation)
    end

  end
end
