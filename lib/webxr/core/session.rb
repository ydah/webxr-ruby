# frozen_string_literal: true

module WebXR
  # XRSession - Represents an XR session
  # Manages the rendering loop and input sources
  class Session < JSWrapper
    include EventTarget

    # @return [String, nil] The session mode ("inline", "immersive-vr", "immersive-ar"),
    #   or nil if the session was not created by System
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
      trackedsourceschange
      visibilitychange
      frameratechange
      visibilitymaskchange
    ].freeze

    # @param js_session [JS::Object] The XRSession JavaScript object
    # @param mode [String, nil] The session mode, which XRSession itself does not expose
    def initialize(js_session, mode: nil)
      super(js_session)
      @mode = mode
      @ended = false
      @animation_frame_id = nil
      @loop_functions = {}.compare_by_identity
      @frame_functions = {}.compare_by_identity
      @pending_frames = Hash.new(0).compare_by_identity
      # Registered outside of #on so that #off(:end) does not remove it
      @end_function = Interop.callback { finish }
      js_call(:addEventListener, "end", @end_function)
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
      js_prop(:supportedFrameRates) && js_floats(:supportedFrameRates)
    end

    # Get the current render state
    # @return [RenderState]
    def render_state
      RenderState.new(js_prop(:renderState))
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
      @ended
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
    # @raise [InvalidStateError] If the browser supports depth sensing but the session was requested without it
    def depth_usage
      js_string(:depthUsage)
    end

    # Get the active depth sensing data format.
    # @return [String, nil]
    # @raise [InvalidStateError] If the browser supports depth sensing but the session was requested without it
    def depth_data_format
      js_string(:depthDataFormat)
    end

    # Get the active depth sensing type.
    # @return [String, nil]
    # @raise [InvalidStateError] If the browser supports depth sensing but the session was requested without it
    def depth_type
      js_string(:depthType)
    end

    # Check whether depth sensing is active.
    # @return [Boolean, nil]
    # @raise [InvalidStateError] If the browser supports depth sensing but the session was requested without it
    def depth_active?
      js_prop(:depthActive) && js_bool(:depthActive)
    end

    # Pause depth sensing if the user agent supports it.
    # @return [void]
    # @raise [InvalidStateError] If called outside of a frame
    def pause_depth_sensing
      js_call(:pauseDepthSensing)
    end

    # Resume depth sensing if the user agent supports it.
    # @return [void]
    # @raise [InvalidStateError] If called outside of a frame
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

    # Update the render state. The new values take effect from the next frame.
    # @param depth_near [Float, nil] Near depth plane
    # @param depth_far [Float, nil] Far depth plane
    # @param inline_vertical_field_of_view [Float, nil] Field of view for inline sessions
    # @param passthrough_fully_obscured [Boolean, nil] Hint that passthrough is not visible
    # @param base_layer [WebGLLayer, nil] The base WebGL layer
    # @param layers [Array<Layer>, nil] Layers for multi-layer rendering
    # @return [void]
    def update_render_state(depth_near: nil, depth_far: nil, inline_vertical_field_of_view: nil,
                            passthrough_fully_obscured: nil, base_layer: nil, layers: nil)
      js_call(:updateRenderState, to_js_object(
        depth_near:, depth_far:, inline_vertical_field_of_view:, passthrough_fully_obscured:, base_layer:, layers:
      ))
    end

    # Update the target frame rate
    # @param rate [Float] The target frame rate in Hz
    # @return [void]
    def update_target_frame_rate(rate)
      js_await(js_call(:updateTargetFrameRate, rate))
    end

    # Request a reference space
    # @param type [String] The reference space type
    # @return [ReferenceSpace, BoundedReferenceSpace]
    def request_reference_space(type)
      js_space = js_await(js_call(:requestReferenceSpace, type))

      case type
      when ReferenceSpaceType::BOUNDED_FLOOR
        BoundedReferenceSpace.new(js_space, self)
      else
        ReferenceSpace.new(js_space, self)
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
      Lighting::Probe.new(js_probe, self)
    end

    # Get image trackability for the session's tracked images.
    # @return [Array<String>]
    def image_trackability
      # Chromium implements an earlier draft, which named the method differently
      method = js_prop(:getTrackedImageScores) ? :getTrackedImageScores : :getImageTrackability
      js_values = js_await(js_call(method))
      js_array_to_a(js_values).map(&:to_s)
    end
    alias get_image_trackability image_trackability

    # Check whether marker tracking is running.
    # @return [Boolean]
    def marker_tracking_active?
      js_bool(:markerTrackingActive)
    end

    # Pause marker tracking.
    # @return [void]
    def pause_marker_tracking
      js_call(:pauseMarkerTracking)
    end

    # Resume marker tracking.
    # @return [void]
    def resume_marker_tracking
      js_call(:resumeMarkerTracking)
    end

    # Request room capture for plane detection when supported.
    # @return [void]
    def initiate_room_capture
      js_await(js_call(:initiateRoomCapture))
    end

    # Request a single animation frame
    # @yield [Float, Frame] The callback receives time and frame
    # @return [Integer, nil] The animation frame handle
    def request_animation_frame(&block)
      return nil unless block

      # Passing the same block on every frame must not create a JS function each time
      @frame_functions[block] ||= requested_frame_callback(block)
      @pending_frames[block] += 1
      @animation_frame_id = js_call(:requestAnimationFrame, @frame_functions[block]).to_i
    end

    # Run a block on every animation frame until the session ends or the returned
    # loop is stopped. Several loops can run at the same time.
    # An exception raised by the block is logged and does not stop the loop.
    # The browser runs no frames until #update_render_state has set a layer to render to.
    # @yield [Float, Frame] The callback receives time and frame
    # @return [AnimationLoop, nil]
    def each_frame(&block)
      return nil unless block

      animation_loop = AnimationLoop.new(self)
      @loop_functions[animation_loop] = frame_callback do |time, frame|
        next Interop.release(@loop_functions.delete(animation_loop)) unless animation_loop.running?

        js_call(:requestAnimationFrame, @loop_functions[animation_loop])
        block.call(time, frame)
      end
      js_call(:requestAnimationFrame, @loop_functions[animation_loop])
      animation_loop
    end

    # Cancel a pending animation frame
    # @param handle [Integer, nil] The handle returned by #request_animation_frame (uses last handle if nil)
    # @return [void]
    def cancel_animation_frame(handle = nil)
      handle ||= @animation_frame_id
      js_call(:cancelAnimationFrame, handle) if handle
    end

    # End the XR session, and wait until it has ended. Does nothing if it has already ended.
    # @return [void]
    def end_session
      return if ended?

      # Browsers refuse to end a session that is already ending
      js_await(@ending ||= js_call(:end))
      @ended = true
      nil
    end

    # Wait until the session ends, whether by #end_session or by the user
    # @return [void]
    def wait_until_end
      return if ended?

      js_await(Interop.next_event(@js, "end"))
      nil
    end

    # Register an event handler. Handlers may wait for promises,
    # e.g. create anchors or request reference spaces.
    # @param event [Symbol, String] The event type, one of EVENTS
    # @yield [SessionEvent] The event callback
    # @return [Proc, nil] The callback, to be passed to #off
    # @raise [ArgumentError] If the event type is unknown
    def on(event, &block)
      add_listener(event_name(event), block) { |js_event| wrap_event(event.to_sym, js_event) }
    end

    # Remove an event handler registered with #on.
    # @param event [Symbol, String]
    # @param callback [Proc, nil] If nil, all handlers for the event are removed.
    # @return [void]
    def off(event, callback = nil)
      remove_listener(event_name(event), callback)
    end

    private

    def finish
      @ended = true
      # The other handlers of the event run after this one, so they cannot be removed yet
      @release_function = Interop.callback { release_callbacks }
      JS.global.call(:setTimeout, @release_function, 0)
    end

    # Otherwise the callbacks would keep the session and everything they refer to alive forever
    def release_callbacks
      remove_all_listeners
      functions = [@end_function, @release_function, *@loop_functions.values, *@frame_functions.values]
      functions.each { |function| Interop.release(function) }
      [@loop_functions, @frame_functions, @pending_frames].each(&:clear)
    end

    def event_name(event)
      raise ArgumentError, "unknown session event: #{event.inspect}" unless EVENTS.include?(event.to_sym)

      event.to_s
    end

    # Releases the block after its last requested frame
    def requested_frame_callback(block)
      frame_callback do |time, frame|
        @pending_frames[block] -= 1
        block.call(time, frame)
      ensure
        unless @pending_frames[block].positive?
          @pending_frames.delete(block)
          function = @frame_functions.delete(block)
          Interop.release(function) if function
        end
      end
    end

    def frame_callback(&block)
      Interop.function do |time, js_frame|
        frame = Frame.new(js_frame, self)
        Interop.run { block.call(time.to_f, frame) }
        frame.mark_inactive!
      end
    end

    def wrap_event(event, js_event)
      case event
      when :select, :selectstart, :selectend, :squeeze, :squeezestart, :squeezeend
        InputSourceEvent.new(js_event, self)
      when :inputsourceschange, :trackedsourceschange
        InputSourcesChangeEvent.new(js_event, self)
      when :visibilitymaskchange
        VisibilityMaskChangeEvent.new(js_event, self)
      else
        SessionEvent.new(js_event, self)
      end
    end
  end
end
