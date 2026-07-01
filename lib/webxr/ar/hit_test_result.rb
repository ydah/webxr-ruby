# frozen_string_literal: true

module WebXR
  module AR
    # XRHitTestResult - Result of a hit test
    class HitTestResult < JSWrapper
      # @param js_result [JS::Object] The XRHitTestResult JavaScript object
      def initialize(js_result)
        super(js_result)
      end

      # Get the pose of the hit point relative to a base space
      # @param base_space [Space] The base reference space
      # @return [Pose, nil]
      def pose(base_space)
        js_pose = js_call(:getPose, base_space.js)
        return nil if js_pose.nil?

        Pose.new(js_pose)
      end
      alias get_pose pose

      # Create an anchor at this hit test result
      # @return [Anchor]
      def create_anchor
        promise = js_call(:createAnchor)
        js_anchor = js_await(promise)
        Anchor.new(js_anchor)
      end
    end

    # XRTransientInputHitTestResult - Hit test result for transient input
    class TransientInputHitTestResult < JSWrapper
      # @param js_result [JS::Object] The XRTransientInputHitTestResult JavaScript object
      def initialize(js_result)
        super(js_result)
      end

      # Get the input source that triggered the hit test
      # @return [InputSource]
      def input_source
        InputSource.new(js_prop(:inputSource))
      end

      # Get all hit test results for this input
      # @return [Array<HitTestResult>]
      def results
        js_results = js_prop(:results)
        return [] if js_results.nil?

        js_array_to_a(js_results).map { |r| HitTestResult.new(r) }
      end
    end
  end
end
