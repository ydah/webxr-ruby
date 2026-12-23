# frozen_string_literal: true

module WebXR
  # XRReferenceSpace - A tracked reference coordinate space
  class ReferenceSpace < Space
    include EventTarget

    # @param js_space [JS::Object] The XRReferenceSpace JavaScript object
    # @param session [Session, nil] The session, whose end removes the reset handlers
    def initialize(js_space, session = nil)
      super(js_space)
      @session = session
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
      self.class.new(js_call(:getOffsetReferenceSpace, origin_offset), @session)
    end

    # Register a callback for reset events
    # Reset events occur when the reference space origin changes
    # (e.g., user recenters the view)
    # @yield [ReferenceSpaceEvent] Called when the space is reset
    # @return [Proc, nil] The callback, to be passed to #off_reset
    def on_reset(&block)
      @remove_handlers ||= proc { off_reset }
      @session&.on(:end, &@remove_handlers)
      add_listener("reset", block) { |js_event| ReferenceSpaceEvent.new(js_event) }
    end

    # Remove a reset event handler.
    # @param callback [Proc, nil] If nil, all reset handlers are removed.
    # @return [void]
    def off_reset(callback = nil)
      remove_listener("reset", callback)
    end
  end
end
