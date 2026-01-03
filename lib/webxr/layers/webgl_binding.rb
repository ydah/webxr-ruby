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

    # Get the camera image for AR
    # @param view [View] The XR view
    # @return [JS::Object, nil] WebGL texture or nil
    def camera_image(view)
      js_call(:getCameraImage, view.js)
    end

    # Get depth information for a view
    # @param view [View] The XR view
    # @return [Depth::WebGLInformation, nil]
    def depth_information(view)
      js_info = js_call(:getDepthInformation, view.js)
      return nil if js_info.nil?

      Depth::WebGLInformation.new(js_info)
    end
  end
end
