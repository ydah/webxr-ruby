# frozen_string_literal: true

module WebXR
  # Event listener bookkeeping for wrappers around a JS EventTarget
  # @api private
  module EventTarget
    private

    # @param event [String] The JS event name
    # @param block [Proc, nil] Called with the wrapped event
    # @yield [JS::Object] Wraps the JS event object
    # @return [Proc, nil] The block, to be passed to #remove_listener
    def add_listener(event, block)
      return nil unless block

      listeners = listeners_for(event)
      return block if listeners.key?(block)

      listeners[block] = Interop.function do |js_event|
        event = nil
        Interop.run { block.call(event = yield(js_event)) }
        event.mark_inactive! if InputSourceEvent === event
      end
      js_call(:addEventListener, event, listeners[block])
      block
    end

    # @param event [String] The JS event name
    # @param block [Proc, nil] If nil, all listeners for the event are removed
    # @return [void]
    def remove_listener(event, block = nil)
      listeners = listeners_for(event)
      (block ? [block] : listeners.keys).each do |key|
        js_callback = listeners.delete(key)
        next unless js_callback

        js_call(:removeEventListener, event, js_callback)
        Interop.release(js_callback)
      end
      nil
    end

    # @param session [Session, nil] The listeners are removed when it ends
    # @return [void]
    def remove_listeners_with(session)
      @remove_listeners ||= proc { remove_all_listeners }
      session&.on(:end, &@remove_listeners)
    end

    # @return [void]
    def remove_all_listeners
      @listeners&.each_key { |event| remove_listener(event) }
    end

    def listeners_for(event)
      @listeners ||= {}
      @listeners[event] ||= {}.compare_by_identity
    end
  end
end
