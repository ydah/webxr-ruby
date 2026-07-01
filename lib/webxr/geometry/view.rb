# frozen_string_literal: true

module WebXR
  # XRView - Represents a single view (eye) for rendering
  class View < JSWrapper
    # @param js_view [JS::Object] The XRView JavaScript object
    def initialize(js_view)
      super(js_view)
    end

    # Get the eye this view is for
    # @return [String] "left", "right", or "none"
    def eye
      js_string(:eye) || Eye::NONE
    end

    # Get the view index for layer APIs.
    # @return [Integer, nil]
    def index
      js_int(:index)
    end

    # Get the 4x4 projection matrix
    # @return [Array<Float>] 16-element array in column-major order
    def projection_matrix
      js_matrix = js_prop(:projectionMatrix)
      js_array_to_a(js_matrix).map(&:to_f)
    end

    # Get the view transform
    # @return [RigidTransform]
    def transform
      RigidTransform.new(js_prop(:transform))
    end

    # Get the raw camera for this view when raw-camera-access is enabled.
    # @return [RawCamera::Camera, nil]
    def camera
      js_camera = js_prop(:camera)
      return nil if js_camera.nil?

      RawCamera::Camera.new(js_camera)
    end

    # Get the visibility mask for this view.
    # @return [VisibilityMask, nil]
    def visibility_mask
      js_mask = js_prop(:visibilityMask)
      return nil if js_mask.nil?

      VisibilityMask.new(js_mask)
    end

    # Get the recommended viewport scale
    # @return [Float, nil]
    def recommended_viewport_scale
      js_float(:recommendedViewportScale)
    end

    # Request a specific viewport scale
    # @param scale [Float] Scale factor (0.0 to 1.0)
    # @return [void]
    def request_viewport_scale(scale)
      js_call(:requestViewportScale, scale)
    end

    # Check if this is the left eye
    # @return [Boolean]
    def left?
      eye == Eye::LEFT
    end

    # Check if this is the right eye
    # @return [Boolean]
    def right?
      eye == Eye::RIGHT
    end

    # Check if this is a mono view (no stereo)
    # @return [Boolean]
    def mono?
      eye == Eye::NONE
    end

    # Check whether this view is a first-person observer view.
    # @return [Boolean]
    def first_person_observer?
      js_bool(:isFirstPersonObserver)
    end

    # Get the view matrix (inverse of transform)
    # Useful for rendering calculations
    # @return [Array<Float>] 16-element array in column-major order
    def view_matrix
      transform.inverse.matrix
    end
  end
end
