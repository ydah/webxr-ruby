# frozen_string_literal: true

module WebXR
  # XRViewGeometry - Projection and pose shared by views and depth information
  module ViewGeometry
    # Get the 4x4 projection matrix
    # @return [Array<Float>] Frozen 16-element array in column-major order
    def projection_matrix
      @projection_matrix ||= js_floats(:projectionMatrix).freeze
    end

    # Get the projection matrix without copying it to Ruby, e.g. to pass it to WebGL
    # @return [JS::Object, nil] Float32Array with 16 elements in column-major order, or nil for
    #   depth information if the browser does not provide it
    def js_projection_matrix
      js_prop(:projectionMatrix)
    end

    # Get the view transform
    # @return [RigidTransform]
    def transform
      @transform ||= RigidTransform.new(js_prop(:transform))
    end

    # Get the view matrix (inverse of transform)
    # Useful for rendering calculations
    # @return [Array<Float>] 16-element array in column-major order
    def view_matrix
      transform.inverse.matrix
    end

    # Get the view matrix without copying it to Ruby, e.g. to pass it to WebGL
    # @return [JS::Object] Float32Array with 16 elements in column-major order
    def js_view_matrix
      transform.inverse.js_matrix
    end
  end
end
