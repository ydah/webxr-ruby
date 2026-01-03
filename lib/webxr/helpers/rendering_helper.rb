# frozen_string_literal: true

module WebXR
  module Helpers
    # RenderingHelper - Simplifies WebXR rendering setup and loop
    class RenderingHelper
      # @return [WebGLLayer, nil] The WebGL layer
      attr_reader :layer

      # @return [Session] The XR session
      attr_reader :session

      # @return [ReferenceSpace] The reference space
      attr_reader :reference_space

      # @param session [Session] The XR session
      # @param gl_context [JS::Object] The WebGL rendering context
      # @param reference_space [ReferenceSpace] The reference space
      def initialize(session, gl_context, reference_space)
        @session = session
        @gl = gl_context
        @reference_space = reference_space
        @layer = nil
        @running = false
      end

      # Setup the WebGL layer
      # @param options [Hash] Layer options
      # @return [WebGLLayer]
      def setup_layer(**options)
        @layer = WebGLLayer.new(@session, @gl, **options)
        @session.update_render_state(base_layer: @layer)
        @layer
      end

      # Run the rendering frame loop
      # @yield [Float, Frame, View, Viewport] Called for each view each frame
      # @return [void]
      def run_frame_loop(&render_callback)
        @running = true

        frame_callback = proc do |time, js_frame|
          next unless @running && !@session.ended?

          # Request next frame
          @session.request_animation_frame(&frame_callback)

          # Wrap the frame
          frame = Frame.new(js_frame)

          # Get viewer pose
          pose = frame.viewer_pose(@reference_space)
          next unless pose

          # Bind framebuffer
          @gl.call(:bindFramebuffer, @gl[:FRAMEBUFFER], @layer.framebuffer)

          # Render each view
          pose.views.each do |view|
            viewport = @layer.viewport(view)
            @gl.call(:viewport, viewport.x, viewport.y, viewport.width, viewport.height)

            render_callback.call(time.to_f, frame, view, viewport)
          end
        end

        @session.request_animation_frame(&frame_callback)
      end

      # Stop the rendering loop
      # @return [void]
      def stop
        @running = false
      end

      # Check if the rendering loop is running
      # @return [Boolean]
      def running?
        @running
      end

      # Clear the framebuffer
      # @param r [Float] Red (0.0 to 1.0)
      # @param g [Float] Green (0.0 to 1.0)
      # @param b [Float] Blue (0.0 to 1.0)
      # @param a [Float] Alpha (0.0 to 1.0)
      # @return [void]
      def clear(r: 0.0, g: 0.0, b: 0.0, a: 1.0)
        @gl.call(:clearColor, r, g, b, a)
        @gl.call(:clear, @gl[:COLOR_BUFFER_BIT] | @gl[:DEPTH_BUFFER_BIT])
      end
    end
  end
end
