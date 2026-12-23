# frozen_string_literal: true

module WebXR
  module Helpers
    # RenderingHelper - Simplifies WebXR rendering setup and loop
    class RenderingHelper
      # @return [WebGLLayer, nil] The WebGL layer
      attr_reader :layer

      # @return [Session] The XR session
      attr_reader :session

      # @return [ReferenceSpace] The reference space, which can be replaced to move the user
      attr_accessor :reference_space

      # @param session [Session] The XR session
      # @param gl_context [JS::Object] The WebGL rendering context
      # @param reference_space [ReferenceSpace] The reference space
      def initialize(session, gl_context, reference_space)
        @session = session
        @gl = gl_context
        @reference_space = reference_space
        @layer = nil
        @loop = nil
      end

      # Setup the WebGL layer. This waits until the context is XR compatible.
      # @param options [Hash] Layer options
      # @return [WebGLLayer]
      def setup_layer(**options)
        WebXR.system.make_xr_compatible(@gl)
        @layer = WebGLLayer.new(@session, @gl, **options)
        @session.update_render_state(base_layer: @layer)
        @layer
      end

      # Run the rendering frame loop until #stop is called or the session ends
      # @param clear_color [Array<Float>, nil] RGBA color to clear the framebuffer with
      #   before the views of each frame are rendered
      # @yield [Float, Frame, View, Viewport] Called for each view each frame
      # @return [void]
      def run_frame_loop(clear_color: nil, &render_callback)
        stop
        @loop = @session.each_frame do |time, frame|
          pose = frame.viewer_pose(@reference_space)
          next unless pose

          @gl.call(:bindFramebuffer, @gl[:FRAMEBUFFER], @layer.framebuffer)
          clear(**%i[r g b a].zip(clear_color).to_h) if clear_color
          pose.views.each { |view| render_view(time, frame, view, &render_callback) }
        end
        nil
      end

      # Stop the rendering loop
      # @return [void]
      def stop
        @loop&.stop
      end

      # Check if the rendering loop is running
      # @return [Boolean]
      def running?
        !@loop.nil? && @loop.running?
      end

      # Clear the whole framebuffer, which is shared by all views.
      # Pass clear_color to #run_frame_loop to clear it once per frame.
      # @param r [Float] Red (0.0 to 1.0)
      # @param g [Float] Green (0.0 to 1.0)
      # @param b [Float] Blue (0.0 to 1.0)
      # @param a [Float] Alpha (0.0 to 1.0)
      # @return [void]
      def clear(r: 0.0, g: 0.0, b: 0.0, a: 1.0)
        @gl.call(:clearColor, r, g, b, a)
        @clear_mask ||= @gl[:COLOR_BUFFER_BIT].to_i | @gl[:DEPTH_BUFFER_BIT].to_i
        @gl.call(:clear, @clear_mask)
      end

      private

      def render_view(time, frame, view)
        viewport = @layer.viewport(view)
        return unless viewport

        @gl.call(:viewport, *viewport.to_a)
        yield time, frame, view, viewport
      end
    end
  end
end
