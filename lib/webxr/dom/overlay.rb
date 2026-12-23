# frozen_string_literal: true

module WebXR
  module DOM
    class << self
      # Register a beforexrselect handler on a DOM overlay root.
      # @param root [JS::Object] DOM element passed as domOverlay.root
      # @yield [OverlayEvent]
      # @return [Object, nil] callback handle to pass to remove_before_xr_select
      def on_before_xr_select(root, &block)
        return nil unless root && block_given?

        js_callback = Interop.callback { |event| block.call(OverlayEvent.new(event)) }
        root.call(:addEventListener, "beforexrselect", js_callback)
        js_callback
      end

      # Remove a beforexrselect handler registered with on_before_xr_select.
      # @param root [JS::Object]
      # @param callback [Object]
      # @return [void]
      def remove_before_xr_select(root, callback)
        return if root.nil? || callback.nil?

        root.call(:removeEventListener, "beforexrselect", callback)
        Interop.release(callback)
      end
    end
  end
end
