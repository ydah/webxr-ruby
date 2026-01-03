# frozen_string_literal: true

module WebXR
  # XRSession - Represents an XR session
  # Manages the rendering loop and input sources
  class Session < JSWrapper
    # @return [String] The session mode ("inline", "immersive-vr", "immersive-ar")
    attr_reader :mode

    # Session event types
    EVENTS = %i[
      end
      select
      selectstart
      selectend
      squeeze
      squeezestart
      squeezeend
      inputsourceschange
      visibilitychange
      frameratechange
    ].freeze

    # @param js_session [JS::Object] The XRSession JavaScript object
    def initialize(js_session)
      super(js_session)
      @mode = js_string(:mode)
      @render_state = nil
      @callbacks = EVENTS.each_with_object({}) { |event, h| h[event] = [] }
      @animation_frame_id = nil
    end

    # Get the current visibility state
    # @return [String] "visible", "visible-blurred", or "hidden"
    def visibility_state
      js_string(:visibilityState)
    end

    # Get the current frame rate
    # @return [Float, nil]
    def frame_rate
      js_float(:frameRate)
    end

    # Get the supported frame rates
    # @return [Array<Float>, nil]
    def supported_frame_rates
      js_array = js_prop(:supportedFrameRates)
      return nil if js_array.nil?

      js_array_to_a(js_array).map(&:to_f)
    end

    # Get the current render state
    # @return [RenderState]
    def render_state
      @render_state ||= RenderState.new(js_prop(:renderState))
    end

    # Get the current input sources
    # @return [InputSourceArray]
    def input_sources
      InputSourceArray.new(js_prop(:inputSources))
    end

    # Get the enabled features for this session
    # @return [Array<String>]
    def enabled_features
      js_array = js_prop(:enabledFeatures)
      return [] if js_array.nil?

      js_array_to_a(js_array).map(&:to_s)
    end

    # Check if system keyboard is supported
    # @return [Boolean]
    def system_keyboard_supported?
      js_bool(:isSystemKeyboardSupported)
    end

    # Get the environment blend mode
    # @return [String] "opaque", "alpha-blend", or "additive"
    def environment_blend_mode
      js_string(:environmentBlendMode)
    end

    # Get the interaction mode
    # @return [String] "screen-space" or "world-space"
    def interaction_mode
      js_string(:interactionMode)
    end

    # Check if the session has ended
    # @return [Boolean]
    def ended?
      js_bool(:ended)
    end

    # Update the render state
    # @param depth_near [Float, nil] Near depth plane
    # @param depth_far [Float, nil] Far depth plane
    # @param inline_vertical_field_of_view [Float, nil] Field of view for inline sessions
    # @param base_layer [WebGLLayer, nil] The base WebGL layer
    # @return [void]
    def update_render_state(depth_near: nil, depth_far: nil, inline_vertical_field_of_view: nil, base_layer: nil)
      js_options = JS.eval("({})")

      js_options[:depthNear] = depth_near if depth_near
      js_options[:depthFar] = depth_far if depth_far
      js_options[:inlineVerticalFieldOfView] = inline_vertical_field_of_view if inline_vertical_field_of_view
      js_options[:baseLayer] = base_layer.js if base_layer

      js_call(:updateRenderState, js_options)
      @render_state = nil # Clear cache
    end

    # Update the target frame rate
    # @param rate [Float] The target frame rate in Hz
    # @return [void]
    def update_target_frame_rate(rate)
      promise = js_call(:updateTargetFrameRate, rate)
      js_await(promise)
    end

    # Request a reference space
    # @param type [String] The reference space type
    # @return [ReferenceSpace, BoundedReferenceSpace]
    def request_reference_space(type)
      promise = js_call(:requestReferenceSpace, type)
      js_space = js_await(promise)

      case type
      when ReferenceSpaceType::BOUNDED_FLOOR
        BoundedReferenceSpace.new(js_space)
      else
        ReferenceSpace.new(js_space)
      end
    end

    # Request an animation frame
    # @yield [Float, Frame] The callback receives time and frame
    # @return [Integer] The animation frame handle
    def request_animation_frame(&block)
      return nil unless block_given?

      js_callback = create_animation_frame_callback(block)
      @animation_frame_id = js_call(:requestAnimationFrame, js_callback)
      @animation_frame_id.to_i
    end

    # Cancel a pending animation frame
    # @param handle [Integer, nil] The animation frame handle (uses last handle if nil)
    # @return [void]
    def cancel_animation_frame(handle = nil)
      handle ||= @animation_frame_id
      js_call(:cancelAnimationFrame, handle) if handle
    end

    # End the XR session
    # @return [void]
    def end_session
      promise = js_call(:end)
      js_await(promise)
    end

    # Register an event handler
    # @param event [Symbol, String] The event type
    # @yield [Event] The event callback
    # @return [void]
    def on(event, &block)
      event_sym = event.to_sym
      return unless @callbacks.key?(event_sym) && block_given?

      @callbacks[event_sym] << block
      setup_event_listener(event_sym) if @callbacks[event_sym].size == 1
    end

    private

    def create_animation_frame_callback(block)
      # Create a JS function that will invoke the Ruby block
      JS.eval("(function(time, frame) {
        return $callback.call(time, frame);
      })")
    end

    def setup_event_listener(event_sym)
      js_event = event_sym.to_s

      callback = ->(js_event_obj) { dispatch_event(event_sym, js_event_obj) }
      js_callback = JS.eval("(function(event) { return $callback.call(event); })")

      js_call(:addEventListener, js_event, js_callback)
    end

    def dispatch_event(event_sym, js_event_obj)
      event = wrap_event(event_sym, js_event_obj)
      @callbacks[event_sym].each { |cb| cb.call(event) }
    end

    def wrap_event(event_sym, js_event_obj)
      case event_sym
      when :select, :selectstart, :selectend, :squeeze, :squeezestart, :squeezeend
        InputSourceEvent.new(js_event_obj)
      when :inputsourceschange
        InputSourcesChangeEvent.new(js_event_obj)
      else
        SessionEvent.new(js_event_obj)
      end
    end
  end
end
