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
        promise = js_call(:requestPersistentHandle)
        js_await(promise).to_s
      end
    end

    # XRAnchorSet - A set of anchors
    class AnchorSet < JSWrapper
      include Enumerable

      # @param js_anchor_set [JS::Object] The XRAnchorSet JavaScript object
      def initialize(js_anchor_set)
        super(js_anchor_set)
      end

      # Get the number of anchors
      # @return [Integer]
      def size
        js_int(:size) || 0
      end
      alias length size

      # Iterate over all anchors
      # @yield [Anchor] Each anchor in the set
      # @return [Enumerator, void]
      def each(&block)
        return enum_for(:each) unless block_given?

        js_call(:forEach, ->(js_anchor) { yield Anchor.new(js_anchor) })
      end

      # Check if the set is empty
      # @return [Boolean]
      def empty?
        size.zero?
      end

      # Convert to array
      # @return [Array<Anchor>]
      def to_a
        anchors = []
        each { |anchor| anchors << anchor }
        anchors
      end
    end
  end
end
