# frozen_string_literal: true

module WebXR
  # XRVisibilityMaskChangeEvent - Event fired when visibility mask geometry changes
  class VisibilityMaskChangeEvent < SessionEvent
    # @return [String, nil]
    def eye
      js_string(:eye)
    end

    # @return [Integer, nil]
    def index
      js_int(:index)
    end

    # The browser provides X, Y pairs; Z is defined to be -1.
    # @return [Array<Hash>] Hashes with :x, :y, :z, :w keys
    def vertices
      js_floats(:vertices).each_slice(2).map { |x, y| { x: x, y: y, z: -1.0, w: 1.0 } }
    end

    # @return [Array<Integer>]
    def indices
      js_uints(:indices)
    end

    # @return [View, nil]
    def view
      js_view = js_prop(:view)
      return nil if js_view.nil?

      View.new(js_view)
    end
  end
end
