# frozen_string_literal: true

module WebXR
  # XRReferenceSpace - A tracked reference coordinate space
  class ReferenceSpace < Space
    # @param js_reference_space [JS::Object] The XRReferenceSpace JavaScript object
    def initialize(js_reference_space)
      super(js_reference_space)
      @reset_callbacks = []
      @reset_js_callback = nil
    end

    # Get the space type
    # @return [String]
    def type
      "reference-space"
    end

    # Create a new reference space with an offset transform
    # @param origin_offset [RigidTransform] The offset transform
    # @return [ReferenceSpace]
    def with_origin_offset(origin_offset)
      js_space = js_call(:getOffsetReferenceSpace, origin_offset.js)
      ReferenceSpace.new(js_space)
    end

    # Register a callback for reset events
    # Reset events occur when the reference space origin changes
    # (e.g., user recenters the view)
    # @yield [ReferenceSpaceEvent] Called when the space is reset
    # @return [void]
    def on_reset(&block)
      return unless block_given?

      @reset_callbacks << block
      setup_reset_listener if @reset_callbacks.size == 1
      block
    end

    # Remove a reset event handler.
    # @param callback [Proc, nil]
    # @return [void]
    def off_reset(callback = nil)
      if callback
        @reset_callbacks.delete(callback)
      else
        @reset_callbacks.clear
      end

      teardown_reset_listener if @reset_callbacks.empty?
    end

    private

    def setup_reset_listener
      callback = ->(js_event) { dispatch_reset(js_event) }
      js_callback = JS.eval("(function(event) { return $callback.call(event); })")
      js_call(:addEventListener, "reset", js_callback)
      @reset_js_callback = js_callback
    end

    def teardown_reset_listener
      return if @reset_js_callback.nil?

      js_call(:removeEventListener, "reset", @reset_js_callback)
      @reset_js_callback = nil
    end

    def dispatch_reset(js_event)
      event = ReferenceSpaceEvent.new(js_event)
      @reset_callbacks.each { |cb| cb.call(event) }
    end
  end
end
