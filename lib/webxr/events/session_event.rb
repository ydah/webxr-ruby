# frozen_string_literal: true

module WebXR
  # XRSessionEvent - Base event for session-related events
  class SessionEvent < JSWrapper
    # @param js_event [JS::Object] The JavaScript event object
    # @param session [Session, nil] The session that fired the event, if already wrapped
    def initialize(js_event, session = nil)
      super(js_event)
      @session = session
    end

    # Get the event type
    # @return [String]
    def type
      js_string(:type) || ""
    end

    # Get the session associated with this event
    # @return [Session]
    def session
      @session ||= Session.new(js_prop(:session))
    end

    # Get the event timestamp
    # @return [Float]
    def time_stamp
      js_float(:timeStamp) || 0.0
    end

    # Check if the event is trusted
    # @return [Boolean]
    def trusted?
      js_bool(:isTrusted)
    end
  end

  # XRInputSourcesChangeEvent - Event fired when input sources change
  class InputSourcesChangeEvent < SessionEvent
    # Get the added input sources
    # @return [Array<InputSource>]
    def added
      js_added = js_prop(:added)
      return [] if js_added.nil?

      js_array_to_a(js_added).map { |s| InputSource.new(s) }
    end

    # Get the removed input sources
    # @return [Array<InputSource>]
    def removed
      js_removed = js_prop(:removed)
      return [] if js_removed.nil?

      js_array_to_a(js_removed).map { |s| InputSource.new(s) }
    end
  end
end
