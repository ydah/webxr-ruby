# frozen_string_literal: true

module WebXR
  # XRRigidTransform - Represents a position and orientation in 3D space
  # Immutable transform consisting of a position and quaternion orientation
  class RigidTransform < JSWrapper
    # Create a new rigid transform
    # @param js_transform [JS::Object, nil] Existing JS transform to wrap
    # @param position [Hash, nil] Position hash with :x, :y, :z, :w keys
    # @param orientation [Hash, nil] Orientation quaternion hash with :x, :y, :z, :w keys
    def initialize(js_transform = nil, position: nil, orientation: nil)
      if js_transform
        super(js_transform)
      else
        js_position = position ? create_dom_point(position) : nil
        js_orientation = orientation ? create_dom_point(orientation) : nil
        js_obj = JS.global[:XRRigidTransform].new(js_position, js_orientation)
        super(js_obj)
      end
    end

    # Get the position as a hash
    # @return [Hash] Hash with :x, :y, :z, :w keys
    def position
      p = js_prop(:position)
      {
        x: p[:x].to_f,
        y: p[:y].to_f,
        z: p[:z].to_f,
        w: p[:w].to_f
      }
    end

    # Get the orientation quaternion as a hash
    # @return [Hash] Hash with :x, :y, :z, :w keys
    def orientation
      o = js_prop(:orientation)
      {
        x: o[:x].to_f,
        y: o[:y].to_f,
        z: o[:z].to_f,
        w: o[:w].to_f
      }
    end

    # Get the 4x4 transformation matrix
    # @return [Array<Float>] 16-element array in column-major order
    def matrix
      js_matrix = js_prop(:matrix)
      js_array_to_a(js_matrix).map(&:to_f)
    end

    # Get the inverse transform
    # @return [RigidTransform]
    def inverse
      RigidTransform.new(js_prop(:inverse))
    end

    # Get the position as a 3-element array [x, y, z]
    # @return [Array<Float>]
    def position_array
      p = position
      [p[:x], p[:y], p[:z]]
    end

    # Get the orientation as a 4-element array [x, y, z, w]
    # @return [Array<Float>]
    def orientation_array
      o = orientation
      [o[:x], o[:y], o[:z], o[:w]]
    end
  end
end
