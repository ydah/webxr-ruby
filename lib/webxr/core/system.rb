# frozen_string_literal: true

module WebXR
  # XRSystem - Entry point for WebXR API
  # Accessed via navigator.xr in JavaScript
  class System < JSWrapper
    include EventTarget

    @instance = nil

    class << self
      # Get the singleton XRSystem instance
      # @return [System, nil] The XRSystem instance, or nil if WebXR is not available
      def instance
        @instance ||= begin
          js_xr = Interop.presence(JS.global[:navigator][:xr])
          js_xr && new(js_xr)
        end
      end

      # Check if WebXR is available in the current environment
      # @return [Boolean]
      def available?
        !instance.nil?
      end

      # Reset the singleton instance (useful for testing)
      # @api private
      def reset_instance!
        @instance = nil
      end
    end

    # Check if a session mode is supported
    # @param mode [String] The session mode ("inline", "immersive-vr", "immersive-ar")
    # @return [Boolean]
    def session_supported?(mode)
      js_await(js_call(:isSessionSupported, mode)) == true
    end

    # Request a new XR session
    # @param mode [String] The session mode
    # @param required_features [Array<String>] Required features for the session
    # @param optional_features [Array<String>] Optional features for the session
    # @param dom_overlay [Hash, nil] DOM overlay options, e.g. { root: element }
    # @param depth_sensing [Hash, nil] Depth sensing preferences
    # @param tracked_images [Array, nil] Image tracking initialization data
    # @param options [Hash] Any other XRSessionInit members in snake_case, e.g. hand_tracking
    # @return [Session] The created XR session
    # @raise [NotSupportedError] If the session mode is not supported
    # @raise [NotAllowedError] If the user denies the session request
    def request_session(mode, required_features: [], optional_features: [],
                        dom_overlay: nil, depth_sensing: nil, tracked_images: nil, **options)
      init = session_init(
        required_features:, optional_features:, dom_overlay:, depth_sensing:, tracked_images:, **options
      )
      Session.new(js_await(js_call(:requestSession, mode, init)), mode: mode)
    end

    # Offer a session that the user can start from the browser's own UI.
    # Waits until the user accepts the offer.
    # @param mode [String] The session mode
    # @param options [Hash] Same options as #request_session
    # @return [Session] The created XR session
    # @raise [NotSupportedError] If the browser does not support offering sessions
    def offer_session(mode, **options)
      raise NotSupportedError, "offerSession is not supported by this browser" unless js_prop(:offerSession)

      Session.new(js_await(js_call(:offerSession, mode, session_init(**options))), mode: mode)
    end

    # Make a WebGL context usable for XR rendering. Not needed for contexts that
    # were created with the xrCompatible attribute.
    # @param context [JS::Object] The WebGL rendering context
    # @return [void]
    # @raise [InvalidStateError] If the context cannot be made compatible
    def make_xr_compatible(context)
      js_await(context.call(:makeXRCompatible))
    end

    # Register a callback for device change events
    # @yield Called when XR devices are connected or disconnected
    # @return [Proc, nil] The callback, to be passed to #off_device_change
    def on_device_change(&block)
      add_listener("devicechange", block) { |event| event }
    end

    # Remove a callback registered with #on_device_change.
    # @param callback [Proc, nil] If nil, all devicechange callbacks are removed.
    # @return [void]
    def off_device_change(callback = nil)
      remove_listener("devicechange", callback)
    end

    private

    def session_init(required_features: [], optional_features: [], **options)
      features = { required_features: required_features, optional_features: optional_features }
      to_js_object(features.reject { |_, names| names.empty? }.merge(options))
    end
  end
end
