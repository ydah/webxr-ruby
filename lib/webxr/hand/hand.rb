# frozen_string_literal: true

module WebXR
  module Hand
    # Joint names as defined in WebXR Hand Input specification
    JOINTS = %w[
      wrist
      thumb-metacarpal
      thumb-phalanx-proximal
      thumb-phalanx-distal
      thumb-tip
      index-finger-metacarpal
      index-finger-phalanx-proximal
      index-finger-phalanx-intermediate
      index-finger-phalanx-distal
      index-finger-tip
      middle-finger-metacarpal
      middle-finger-phalanx-proximal
      middle-finger-phalanx-intermediate
      middle-finger-phalanx-distal
      middle-finger-tip
      ring-finger-metacarpal
      ring-finger-phalanx-proximal
      ring-finger-phalanx-intermediate
      ring-finger-phalanx-distal
      ring-finger-tip
      pinky-finger-metacarpal
      pinky-finger-phalanx-proximal
      pinky-finger-phalanx-intermediate
      pinky-finger-phalanx-distal
      pinky-finger-tip
    ].freeze

    # Number of joints in a hand
    JOINT_COUNT = 25

    # XRHand - Represents a tracked hand with 25 joints
    class Hand < JSWrapper
      include Enumerable

      # @param js_hand [JS::Object] The XRHand JavaScript object
      def initialize(js_hand)
        super(js_hand)
      end

      # Get the number of joints
      # @return [Integer] Always 25 for a complete hand
      def size
        js_int(:size) || JOINT_COUNT
      end
      alias length size

      # Get a joint space by name or index
      # @param key [String, Integer] Joint name or index
      # @return [JointSpace, nil]
      def [](key)
        js_joint = case key
                   when Integer
                     joint_name = JOINTS[key]
                     return nil unless joint_name

                     js_call(:get, joint_name)
                   when String, Symbol
                     js_call(:get, key.to_s)
                   end

        return nil if js_joint.nil?

        JointSpace.new(js_joint)
      end

      # Get a joint space by name
      # @param name [String] The joint name
      # @return [JointSpace, nil]
      def get(name)
        js_joint = js_call(:get, name)
        return nil if js_joint.nil?

        JointSpace.new(js_joint)
      end

      # Iterate over all joint spaces
      # @yield [String, JointSpace] Joint name and joint space
      # @return [Enumerator, void]
      def each(&block)
        return enum_for(:each) unless block_given?

        JOINTS.each do |name|
          joint = get(name)
          yield name, joint if joint
        end
      end

      # Get all joint spaces as an array
      # @return [Array<JointSpace>]
      def to_a
        JOINTS.map { |name| get(name) }.compact
      end

      # Get the wrist joint
      # @return [JointSpace, nil]
      def wrist
        get("wrist")
      end

      # Get thumb joints
      # @return [Array<JointSpace>]
      def thumb
        %w[thumb-metacarpal thumb-phalanx-proximal thumb-phalanx-distal thumb-tip].map { |n| get(n) }.compact
      end

      # Get the thumb tip
      # @return [JointSpace, nil]
      def thumb_tip
        get("thumb-tip")
      end

      # Get index finger joints
      # @return [Array<JointSpace>]
      def index_finger
        %w[
          index-finger-metacarpal
          index-finger-phalanx-proximal
          index-finger-phalanx-intermediate
          index-finger-phalanx-distal
          index-finger-tip
        ].map { |n| get(n) }.compact
      end

      # Get the index finger tip
      # @return [JointSpace, nil]
      def index_finger_tip
        get("index-finger-tip")
      end

      # Get middle finger joints
      # @return [Array<JointSpace>]
      def middle_finger
        %w[
          middle-finger-metacarpal
          middle-finger-phalanx-proximal
          middle-finger-phalanx-intermediate
          middle-finger-phalanx-distal
          middle-finger-tip
        ].map { |n| get(n) }.compact
      end

      # Get the middle finger tip
      # @return [JointSpace, nil]
      def middle_finger_tip
        get("middle-finger-tip")
      end

      # Get ring finger joints
      # @return [Array<JointSpace>]
      def ring_finger
        %w[
          ring-finger-metacarpal
          ring-finger-phalanx-proximal
          ring-finger-phalanx-intermediate
          ring-finger-phalanx-distal
          ring-finger-tip
        ].map { |n| get(n) }.compact
      end

      # Get the ring finger tip
      # @return [JointSpace, nil]
      def ring_finger_tip
        get("ring-finger-tip")
      end

      # Get pinky finger joints
      # @return [Array<JointSpace>]
      def pinky_finger
        %w[
          pinky-finger-metacarpal
          pinky-finger-phalanx-proximal
          pinky-finger-phalanx-intermediate
          pinky-finger-phalanx-distal
          pinky-finger-tip
        ].map { |n| get(n) }.compact
      end

      # Get the pinky finger tip
      # @return [JointSpace, nil]
      def pinky_finger_tip
        get("pinky-finger-tip")
      end

      # Get all finger tips
      # @return [Array<JointSpace>]
      def finger_tips
        [thumb_tip, index_finger_tip, middle_finger_tip, ring_finger_tip, pinky_finger_tip].compact
      end
    end
  end
end
