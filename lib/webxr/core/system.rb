# frozen_string_literal: true

module WebXR
  # XRSystem - Entry point for WebXR API
  # Accessed via navigator.xr in JavaScript
  class System < JSWrapper
    @instance = nil

    class << self
      # Get the singleton XRSystem instance
      # @return [System, nil] The XRSystem instance, or nil if WebXR is not available
      def instance
        @instance ||= begin
          js_xr = JS.global[:navigator][:xr]
          js_xr.nil? ? nil : new(js_xr)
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

    # @param js_xr [JS::Object] The navigator.xr JavaScript object
    def initialize(js_xr)
      super(js_xr)
      @device_change_callbacks = []
      @device_change_js_callback = nil
    end

    # Check if a session mode is supported
    # @param mode [String] The session mode ("inline", "immersive-vr", "immersive-ar")
    # @return [Boolean]
    def session_supported?(mode)
      promise = js_call(:isSessionSupported, mode)
      result = js_await(promise)
      !!result
    end

    # Request a new XR session
    # @param mode [String] The session mode
    # @param required_features [Array<String>] Required features for the session
    # @param optional_features [Array<String>] Optional features for the session
    # @param dom_overlay [Hash, nil] DOM overlay options, e.g. { root: element }
    # @param depth_sensing [Hash, nil] Depth sensing preferences
    # @param tracked_images [Array, nil] Image tracking initialization data
    # @return [Session] The created XR session
    # @raise [NotSupportedError] If the session mode is not supported
    # @raise [NotAllowedError] If the user denies the session request
    def request_session(mode, required_features: [], optional_features: [],
                        dom_overlay: nil, depth_sensing: nil, tracked_images: nil, **options)
      js_options = build_session_options(
        required_features: required_features,
        optional_features: optional_features,
        dom_overlay: dom_overlay,
        depth_sensing: depth_sensing,
        tracked_images: tracked_images,
        additional_options: options
      )

      promise = js_call(:requestSession, mode, js_options)
      js_session = js_await(promise)
      Session.new(js_session)
    rescue JS::Error => e
      handle_js_error(e)
    end

    # Register a callback for device change events
    # @yield Called when XR devices are connected or disconnected
    # @return [void]
    def on_device_change(&block)
      return unless block_given?

      @device_change_callbacks << block
      setup_device_change_listener if @device_change_callbacks.size == 1
      block
    end

    # Remove a callback registered with #on_device_change.
    # @param callback [Proc, nil] If nil, all devicechange callbacks are removed.
    # @return [void]
    def off_device_change(callback = nil)
      if callback
        @device_change_callbacks.delete(callback)
      else
        @device_change_callbacks.clear
      end

      teardown_device_change_listener if @device_change_callbacks.empty?
    end

    private

    def build_session_options(required_features:, optional_features:, dom_overlay:,
                              depth_sensing:, tracked_images:, additional_options:)
      js_options = JS.eval("({})")

      unless required_features.empty?
        js_required = to_js_array(required_features)
        js_options[:requiredFeatures] = js_required
      end

      unless optional_features.empty?
        js_optional = to_js_array(optional_features)
        js_options[:optionalFeatures] = js_optional
      end

      js_options[:domOverlay] = to_js_value(dom_overlay) if dom_overlay
      js_options[:depthSensing] = to_js_value(depth_sensing) if depth_sensing
      js_options[:trackedImages] = to_js_value(tracked_images) if tracked_images
      additional_options.each do |key, value|
        js_options[camelize_option(key)] = to_js_value(value) unless value.nil?
      end

      js_options
    end

    def camelize_option(key)
      key.to_s.gsub(/_([a-z])/) { Regexp.last_match(1).upcase }
    end

    def setup_device_change_listener
      callback = ->(event) { dispatch_device_change(event) }
      js_callback = JS.eval("(function(event) { return $callback.call(event); })")
      js_call(:addEventListener, "devicechange", js_callback)
      @device_change_js_callback = js_callback
    end

    def teardown_device_change_listener
      return if @device_change_js_callback.nil?

      js_call(:removeEventListener, "devicechange", @device_change_js_callback)
      @device_change_js_callback = nil
    end

    def dispatch_device_change(event)
      @device_change_callbacks.each { |cb| cb.call(event) }
    end

    def handle_js_error(error)
      message = error.message.to_s

      case message
      when /NotSupportedError/
        raise NotSupportedError, message
      when /SecurityError/
        raise SecurityError, message
      when /NotAllowedError/
        raise NotAllowedError, message
      when /InvalidStateError/
        raise InvalidStateError, message
      else
        raise Error, message
      end
    end
  end
end
