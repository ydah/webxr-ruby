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
      visibilitymaskchange
    ].freeze

    # @param js_session [JS::Object] The XRSession JavaScript object
    def initialize(js_session)
      super(js_session)
      @mode = js_string(:mode)
      @render_state = nil
      @callbacks = EVENTS.each_with_object({}) { |event, h| h[event] = [] }
      @js_event_callbacks = {}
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

    # Get transient input sources tracked by the session.
    # @return [InputSourceArray]
    def tracked_sources
      InputSourceArray.new(js_prop(:trackedSources))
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

    # Check whether passthrough camera content is fully obscured.
    # @return [Boolean]
    def passthrough_fully_obscured?
      render_state.passthrough_fully_obscured?
    end

    # Get the DOM overlay state when the dom-overlay feature is enabled.
    # @return [DOM::OverlayState, nil]
    def dom_overlay_state
      js_state = js_prop(:domOverlayState)
      return nil if js_state.nil?

      DOM::OverlayState.new(js_state)
    end

    # Get the active depth sensing usage.
    # @return [String, nil]
    def depth_usage
      js_string(:depthUsage)
    end

    # Get the active depth sensing data format.
    # @return [String, nil]
    def depth_data_format
      js_string(:depthDataFormat)
    end

    # Get the active depth sensing type.
    # @return [String, nil]
    def depth_type
      js_string(:depthType)
    end

    # Check whether depth sensing is active.
    # @return [Boolean, nil]
    def depth_active?
      value = js_prop(:depthActive)
      value.nil? ? nil : !!value
    end

    # Pause depth sensing if the user agent supports it.
    # @return [void]
    def pause_depth_sensing
      js_call(:pauseDepthSensing)
    end

    # Resume depth sensing if the user agent supports it.
    # @return [void]
    def resume_depth_sensing
      js_call(:resumeDepthSensing)
    end

    # Get the preferred reflection format for light estimation.
    # @return [String, nil]
    def preferred_reflection_format
      js_string(:preferredReflectionFormat)
    end

    # Get the maximum number of render layers supported by the session.
    # @return [Integer, nil]
    def max_render_layers
      js_int(:maxRenderLayers)
    end

    # Update the render state
    # @param depth_near [Float, nil] Near depth plane
    # @param depth_far [Float, nil] Far depth plane
    # @param inline_vertical_field_of_view [Float, nil] Field of view for inline sessions
    # @param base_layer [WebGLLayer, nil] The base WebGL layer
    # @return [void]
    def update_render_state(depth_near: nil, depth_far: nil, inline_vertical_field_of_view: nil,
                            base_layer: nil, layers: nil)
      js_options = JS.eval("({})")

      js_options[:depthNear] = depth_near unless depth_near.nil?
      js_options[:depthFar] = depth_far unless depth_far.nil?
      js_options[:inlineVerticalFieldOfView] = inline_vertical_field_of_view unless inline_vertical_field_of_view.nil?
      js_options[:baseLayer] = base_layer.js if base_layer
      js_options[:layers] = to_js_array(layers) if layers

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

    # Request a hit test source.
    # @param space [Space] The space used as the hit test ray origin
    # @param entity_types [Array<String>, nil] Entity types to test against
    # @param offset_ray [AR::Ray, nil] Optional ray offset
    # @return [AR::HitTestSource]
    def request_hit_test_source(space:, entity_types: nil, offset_ray: nil)
      options = { space: space }
      options[:entityTypes] = entity_types if entity_types
      options[:offsetRay] = offset_ray if offset_ray

      js_source = js_await(js_call(:requestHitTestSource, to_js_object(options)))
      AR::HitTestSource.new(js_source)
    end

    # Request a hit test source for transient input.
    # @param profile [String] Input profile to match
    # @param entity_types [Array<String>, nil] Entity types to test against
    # @param offset_ray [AR::Ray, nil] Optional ray offset
    # @return [AR::TransientInputHitTestSource]
    def request_hit_test_source_for_transient_input(profile:, entity_types: nil, offset_ray: nil)
      options = { profile: profile }
      options[:entityTypes] = entity_types if entity_types
      options[:offsetRay] = offset_ray if offset_ray

      js_source = js_await(js_call(:requestHitTestSourceForTransientInput, to_js_object(options)))
      AR::TransientInputHitTestSource.new(js_source)
    end

    # Get persistent anchor handles known to this session.
    # @return [Array<String>]
    def persistent_anchors
      js_anchors = js_prop(:persistentAnchors)
      return [] if js_anchors.nil?

      js_array_to_a(js_anchors).map(&:to_s)
    end

    # Restore a previously persisted anchor.
    # @param uuid [String] Persistent anchor handle
    # @return [AR::Anchor]
    def restore_persistent_anchor(uuid)
      js_anchor = js_await(js_call(:restorePersistentAnchor, uuid))
      AR::Anchor.new(js_anchor)
    end

    # Delete a persistent anchor handle.
    # @param uuid [String] Persistent anchor handle
    # @return [void]
    def delete_persistent_anchor(uuid)
      js_await(js_call(:deletePersistentAnchor, uuid))
    end

    # Request a light probe for lighting estimation.
    # @param reflection_format [String, nil] Preferred reflection cube map format
    # @return [Lighting::Probe]
    def request_light_probe(reflection_format: nil)
      options = {}
      options[:reflectionFormat] = reflection_format if reflection_format

      js_probe = js_await(js_call(:requestLightProbe, to_js_object(options)))
      Lighting::Probe.new(js_probe)
    end

    # Get image trackability for the session's tracked images.
    # @return [Array<String>]
    def image_trackability
      js_values = js_await(js_call(:getImageTrackability))
      js_array_to_a(js_values).map(&:to_s)
    end
    alias get_image_trackability image_trackability

    # Request room capture for plane detection when supported.
    # @return [void]
    def initiate_room_capture
      js_await(js_call(:initiateRoomCapture))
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
      block
    end

    # Remove an event handler registered with #on.
    # @param event [Symbol, String]
    # @param callback [Proc, nil] If nil, all handlers for the event are removed.
    # @return [void]
    def off(event, callback = nil)
      event_sym = event.to_sym
      return unless @callbacks.key?(event_sym)

      if callback
        @callbacks[event_sym].delete(callback)
      else
        @callbacks[event_sym].clear
      end

      teardown_event_listener(event_sym) if @callbacks[event_sym].empty?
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
      @js_event_callbacks[event_sym] = js_callback
    end

    def teardown_event_listener(event_sym)
      js_callback = @js_event_callbacks.delete(event_sym)
      return if js_callback.nil?

      js_call(:removeEventListener, event_sym.to_s, js_callback)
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
      when :visibilitymaskchange
        VisibilityMaskChangeEvent.new(js_event_obj)
      else
        SessionEvent.new(js_event_obj)
      end
    end
  end
end
