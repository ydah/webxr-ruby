# frozen_string_literal: true

module WebXR
  # XRSpace - Base class for coordinate spaces
  # Represents a coordinate system that can be tracked in XR
  class Space < JSWrapper
    # @param js_space [JS::Object] The XRSpace JavaScript object
    def initialize(js_space)
      super(js_space)
    end

    # Get the space type (for debugging/identification)
    # @return [String]
    def type
      "space"
    end
  end
end
