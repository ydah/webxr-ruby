# frozen_string_literal: true

module WebXR
  # XRReferenceSpaceEvent - Event fired when a reference space is reset
  class ReferenceSpaceEvent < JSWrapper
    # @param js_event [JS::Object] The JavaScript event object
    def initialize(js_event)
      super(js_event)
    end

    # Get the event type
    # @return [String]
    def type
      js_string(:type) || ""
    end

    # Get the reference space that was reset
    # @return [ReferenceSpace]
    def reference_space
      ReferenceSpace.new(js_prop(:referenceSpace))
    end

    # Get the transform representing the change in origin
    # @return [RigidTransform, nil]
    def transform
      js_transform = js_prop(:transform)
      return nil if js_transform.nil?

      RigidTransform.new(js_transform)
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
end
