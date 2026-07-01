# frozen_string_literal: true

module WebXR
  # XRWebGLBinding - Provides advanced WebGL layer functionality
  class WebGLBinding < JSWrapper
    # @param session [Session] The XR session
    # @param context [JS::Object] The WebGL2 rendering context
    def initialize(session, context)
      js_binding = JS.global[:XRWebGLBinding].new(session.js, context)
      super(js_binding)
      @context = context
    end

    # Get the native projection scale factor
    # @return [Float]
    def native_projection_scale_factor
      js_float(:nativeProjectionScaleFactor) || 1.0
    end

    # Check if HDR is supported
    # @return [Boolean]
    def hdr_supported?
      js_bool(:usesDepthValues)
    end
    alias uses_depth_values? hdr_supported?

    # Create a projection layer.
    # @return [ProjectionLayer]
    def create_projection_layer(**options)
      ProjectionLayer.new(js_call(:createProjectionLayer, to_layer_options(options)))
    end

    # Create a quad layer.
    # @return [QuadLayer]
    def create_quad_layer(**options)
      QuadLayer.new(js_call(:createQuadLayer, to_layer_options(options)))
    end

    # Create a cylinder layer.
    # @return [CylinderLayer]
    def create_cylinder_layer(**options)
      CylinderLayer.new(js_call(:createCylinderLayer, to_layer_options(options)))
    end

    # Create an equirectangular layer.
    # @return [EquirectLayer]
    def create_equirect_layer(**options)
      EquirectLayer.new(js_call(:createEquirectLayer, to_layer_options(options)))
    end

    # Create a cube layer.
    # @return [CubeLayer]
    def create_cube_layer(**options)
      CubeLayer.new(js_call(:createCubeLayer, to_layer_options(options)))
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

    private

    def to_layer_options(options)
      js_options = JS.eval("({})")
      options.each do |key, value|
        js_options[camelize_option(key)] = to_js_value(value) unless value.nil?
      end
      js_options
    end

    def camelize_option(key)
      key.to_s.gsub(/_([a-z])/) { Regexp.last_match(1).upcase }
    end
  end
end
