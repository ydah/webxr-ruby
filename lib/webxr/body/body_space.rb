# frozen_string_literal: true

module WebXR
  module Body
    # XRBodySpace - A tracked body joint space.
    class BodySpace < Space
      # @return [String]
      def joint_name
        js_string(:jointName) || ""
      end

      # @return [String]
      def type
        "body-space"
      end
    end
  end
end
