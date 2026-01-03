# frozen_string_literal: true

module WebXR
  module AR
    # XRHitTestSource - Source for performing hit tests
    class HitTestSource < JSWrapper
      # @param js_hit_test_source [JS::Object] The XRHitTestSource JavaScript object
      def initialize(js_hit_test_source)
        super(js_hit_test_source)
      end

      # Cancel the hit test source
      # Once cancelled, the source cannot be used for further hit tests
      # @return [void]
      def cancel
        js_call(:cancel)
      end
    end

    # XRTransientInputHitTestSource - Hit test source for transient input
    class TransientInputHitTestSource < JSWrapper
      # @param js_source [JS::Object] The XRTransientInputHitTestSource JavaScript object
      def initialize(js_source)
        super(js_source)
      end

      # Cancel the hit test source
      # @return [void]
      def cancel
        js_call(:cancel)
      end
    end
  end
end
