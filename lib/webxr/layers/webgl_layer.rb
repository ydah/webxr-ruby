# frozen_string_literal: true

module WebXR
  # XRWebGLLayer - WebGL rendering layer for XR
  class WebGLLayer < Layer
    # Create a new WebGL layer
    # @param session [Session] The XR session
    # @param context [JS::Object] The WebGL rendering context
    # @param antialias [Boolean] Enable antialiasing
    # @param depth [Boolean] Enable depth buffer
    # @param stencil [Boolean] Enable stencil buffer
    # @param alpha [Boolean] Enable alpha channel
    # @param ignore_depth_values [Boolean] Ignore compositor depth values
    # @param framebuffer_scale_factor [Float] Framebuffer scale factor
    def initialize(session, context, antialias: true, depth: true, stencil: false,
                   alpha: true, ignore_depth_values: false, framebuffer_scale_factor: 1.0)
      js_options = to_js_object(
        antialias:, depth:, stencil:, alpha:, ignore_depth_values:, framebuffer_scale_factor:
      )
      super(js_new(:XRWebGLLayer, session, context, js_options))
      @context = context
    end

    # Wrap an existing JS XRWebGLLayer
    # @param js_layer [JS::Object] The JavaScript XRWebGLLayer
    # @return [WebGLLayer]
    def self.wrap(js_layer)
      layer = allocate
      layer.instance_variable_set(:@js, js_layer)
      layer
    end

    # Get the native framebuffer scale factor for a session
    # @param session [Session] The XR session
    # @return [Float]
    def self.native_framebuffer_scale_factor(session)
      JS.global[:XRWebGLLayer].call(:getNativeFramebufferScaleFactor, session.js).to_f
    end

    # Check if antialiasing is enabled
    # @return [Boolean]
    def antialias?
      js_bool(:antialias)
    end

    # Check if depth values are ignored
    # @return [Boolean]
    def ignore_depth_values?
      js_bool(:ignoreDepthValues)
    end

    # Get the fixed foveation level
    # @return [Float, nil] 0.0 to 1.0, or nil if not supported
    def fixed_foveation
      js_float(:fixedFoveation)
    end

    # Set the fixed foveation level
    # @param value [Float] 0.0 (no foveation) to 1.0 (maximum foveation)
    def fixed_foveation=(value)
      js_set(:fixedFoveation, value)
    end

    # Get the WebGL framebuffer
    # @return [JS::Object, nil] The WebGL framebuffer, or nil to render to the canvas
    def framebuffer
      js_prop(:framebuffer)
    end

    # Get the framebuffer width in pixels
    # @return [Integer]
    def framebuffer_width
      js_int(:framebufferWidth) || 0
    end

    # Get the framebuffer height in pixels
    # @return [Integer]
    def framebuffer_height
      js_int(:framebufferHeight) || 0
    end

    # Get the viewport for a specific view
    # @param view [View] The XR view
    # @return [Viewport, nil] nil if the view has no viewport in this layer
    def viewport(view)
      js_viewport = js_call(:getViewport, view)
      js_viewport && Viewport.new(js_viewport)
    end

    # Get the framebuffer dimensions as a hash
    # @return [Hash] Hash with :width, :height keys
    def framebuffer_size
      { width: framebuffer_width, height: framebuffer_height }
    end
  end
end
