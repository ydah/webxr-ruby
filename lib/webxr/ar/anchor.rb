# frozen_string_literal: true

module WebXR
  module AR
    # XRAnchor - An anchor in the real world
    # Anchors are used to place virtual content at fixed positions in AR
    class Anchor < JSWrapper
      # @param js_anchor [JS::Object] The XRAnchor JavaScript object
      def initialize(js_anchor)
        super(js_anchor)
        @deleted = false
      end

      # Get the anchor's coordinate space
      # @return [Space]
      def anchor_space
        Space.new(js_prop(:anchorSpace))
      end

      # Delete the anchor
      # After deletion, the anchor cannot be used
      # @return [void]
      def delete
        js_call(:delete)
        @deleted = true
      end

      # Check if the anchor has been deleted
      # @return [Boolean]
      def deleted?
        @deleted
      end

      # Request persistent handle for this anchor
      # Allows the anchor to be restored in future sessions
      # @return [String] The persistent handle
      def request_persistent_handle
        js_await(js_call(:requestPersistentHandle)).to_s
      end
    end

    # XRAnchorSet - A set of anchors
    class AnchorSet < JSSet
      private

      def wrap_item(js_anchor)
        Anchor.new(js_anchor)
      end
    end
  end
end
