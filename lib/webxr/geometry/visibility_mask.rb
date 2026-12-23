# frozen_string_literal: true

module WebXR
  # XRVisibilityMask - Per-view visibility mask geometry
  class VisibilityMask < JSWrapper
    # @param js_mask [JS::Object] The XRVisibilityMask JavaScript object
    def initialize(js_mask)
      super(js_mask)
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
  end
end
