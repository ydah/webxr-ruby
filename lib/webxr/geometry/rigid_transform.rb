# frozen_string_literal: true

module WebXR
  # XRRigidTransform - Represents a position and orientation in 3D space
  # Immutable transform consisting of a position and quaternion orientation
  class RigidTransform < JSWrapper
    # Browsers fill in missing coordinates, but the Immersive Web Emulator turns them into NaN
    ORIGIN = { x: 0, y: 0, z: 0, w: 1 }.freeze
    private_constant :ORIGIN

    # Create a new rigid transform
    # @param js_transform [JS::Object, nil] Existing JS transform to wrap
    # @param position [Hash, nil] Position hash with :x, :y, :z, :w keys
    # @param orientation [Hash, nil] Orientation quaternion hash with :x, :y, :z, :w keys
    def initialize(js_transform = nil, position: nil, orientation: nil)
      if js_transform
        super(js_transform)
      else
        js_points = [position, orientation].map { |point| to_js_object(ORIGIN.merge(point || {})) }
        super(js_new(:XRRigidTransform, *js_points))
      end
    end

    # Get the position as a hash
    # @return [Hash] Frozen hash with :x, :y, :z, :w keys
    def position
      @position ||= js_point(:position).freeze
    end

    # Get the orientation quaternion as a hash
    # @return [Hash] Frozen hash with :x, :y, :z, :w keys
    def orientation
      @orientation ||= js_point(:orientation).freeze
    end

    # Get the 4x4 transformation matrix
    # @return [Array<Float>] Frozen 16-element array in column-major order
    def matrix
      @matrix ||= js_floats(:matrix).freeze
    end

    # Get the matrix without copying it to Ruby, e.g. to pass it to WebGL
    # @return [JS::Object] Float32Array with 16 elements in column-major order
    def js_matrix
      js_prop(:matrix)
    end

    # Get the inverse transform
    # @return [RigidTransform]
    def inverse
      @inverse ||= RigidTransform.new(js_prop(:inverse))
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

    # Combine two transforms. The result applies the other transform first.
    # @param other [RigidTransform]
    # @return [RigidTransform]
    def *(other)
      RigidTransform.new(
        position: transform_point(other.position),
        orientation: multiply_quaternions(orientation, other.orientation)
      )
    end

    # Transform a point, applying both rotation and translation
    # @param point [Hash] Hash with :x, :y, :z keys
    # @return [Hash] Hash with :x, :y, :z keys
    def transform_point(point)
      rotated = transform_direction(point)
      { x: rotated[:x] + position[:x], y: rotated[:y] + position[:y], z: rotated[:z] + position[:z] }
    end

    # Transform a direction, applying only rotation
    # @param direction [Hash] Hash with :x, :y, :z keys
    # @return [Hash] Hash with :x, :y, :z keys
    def transform_direction(direction)
      x, y, z = direction.values_at(:x, :y, :z)
      m = matrix
      {
        x: m[0] * x + m[4] * y + m[8] * z,
        y: m[1] * x + m[5] * y + m[9] * z,
        z: m[2] * x + m[6] * y + m[10] * z
      }
    end

    # Get the direction this transform faces, which is -Z in WebXR
    # @return [Hash] Unit vector with :x, :y, :z keys
    def forward
      transform_direction(x: 0.0, y: 0.0, z: -1.0)
    end

    private

    def multiply_quaternions(a, b)
      ax, ay, az, aw = a.values_at(:x, :y, :z, :w)
      bx, by, bz, bw = b.values_at(:x, :y, :z, :w)
      {
        x: aw * bx + ax * bw + ay * bz - az * by,
        y: aw * by - ax * bz + ay * bw + az * bx,
        z: aw * bz + ax * by - ay * bx + az * bw,
        w: aw * bw - ax * bx - ay * by - az * bz
      }
    end
  end
end
