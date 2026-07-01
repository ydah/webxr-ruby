# frozen_string_literal: true

module WebXR
  # XRSubImage - Base sub-image for a composition layer
  class SubImage < JSWrapper
    # @param js_subimage [JS::Object] The XRSubImage JavaScript object
    def initialize(js_subimage)
      super(js_subimage)
    end

    # Get the viewport for this sub-image.
    # @return [Viewport]
    def viewport
      Viewport.new(js_prop(:viewport))
    end
  end
end
