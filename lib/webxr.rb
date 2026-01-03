# frozen_string_literal: true

require_relative "webxr/version"
require_relative "webxr/errors"
require_relative "webxr/constants"
require_relative "webxr/js_wrapper"

# Core classes
require_relative "webxr/core/system"
require_relative "webxr/core/session"
require_relative "webxr/core/frame"
require_relative "webxr/core/render_state"

# Spaces
require_relative "webxr/spaces/space"
require_relative "webxr/spaces/reference_space"
require_relative "webxr/spaces/bounded_reference_space"

# Geometry
require_relative "webxr/geometry/rigid_transform"
require_relative "webxr/geometry/pose"
require_relative "webxr/geometry/viewer_pose"
require_relative "webxr/geometry/view"
require_relative "webxr/geometry/viewport"

# Input
require_relative "webxr/input/input_source"
require_relative "webxr/input/input_source_array"
require_relative "webxr/input/gamepad"
require_relative "webxr/input/gamepad_button"

# Layers
require_relative "webxr/layers/layer"
require_relative "webxr/layers/webgl_layer"
require_relative "webxr/layers/webgl_binding"
require_relative "webxr/layers/webgl_sub_image"

# Events
require_relative "webxr/events/session_event"
require_relative "webxr/events/input_source_event"
require_relative "webxr/events/reference_space_event"

# Hand Tracking
require_relative "webxr/hand/joint_space"
require_relative "webxr/hand/joint_pose"
require_relative "webxr/hand/hand"

# AR Features
require_relative "webxr/ar/ray"
require_relative "webxr/ar/anchor"
require_relative "webxr/ar/hit_test_source"
require_relative "webxr/ar/hit_test_result"

# Helpers
require_relative "webxr/helpers/session_manager"
require_relative "webxr/helpers/rendering_helper"
require_relative "webxr/helpers/input_helper"

module WebXR
  class << self
    # Check if WebXR is available in the current environment
    # @return [Boolean]
    def available?
      System.available?
    end

    # Get the XRSystem singleton instance
    # @return [System, nil]
    def system
      System.instance
    end
  end
end
