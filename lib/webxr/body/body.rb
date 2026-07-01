# frozen_string_literal: true

module WebXR
  module Body
    JOINTS = BodyJoint::ALL
    JOINT_COUNT = JOINTS.length

    # XRBody - Collection of tracked body joint spaces.
    class Body < JSWrapper
      include Enumerable

      # @return [Integer]
      def size
        js_int(:size) || JOINT_COUNT
      end
      alias length size

      # @param key [String, Symbol, Integer]
      # @return [BodySpace, nil]
      def [](key)
        case key
        when Integer
          joint_name = JOINTS[key]
          joint_name ? get(joint_name) : nil
        when String, Symbol
          get(key.to_s)
        end
      end

      # @param joint_name [String]
      # @return [BodySpace, nil]
      def get(joint_name)
        js_space = js_call(:get, joint_name)
        return nil if js_space.nil?

        BodySpace.new(js_space)
      end

      # @yield [String, BodySpace]
      # @return [Enumerator, void]
      def each(&block)
        return enum_for(:each) unless block_given?

        JOINTS.each do |joint_name|
          space = get(joint_name)
          yield joint_name, space if space
        end
      end

      # @return [Array<BodySpace>]
      def to_a
        JOINTS.map { |joint_name| get(joint_name) }.compact
      end
    end
  end
end
