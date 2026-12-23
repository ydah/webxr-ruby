# frozen_string_literal: true

require_relative "webxr/version"
require_relative "webxr/errors"
require_relative "webxr/constants"
require_relative "webxr/interop"
require_relative "webxr/event_target"
require_relative "webxr/collection"
require_relative "webxr/js_wrapper"

# Core classes
require_relative "webxr/core/system"
require_relative "webxr/core/session"
require_relative "webxr/core/animation_loop"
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
require_relative "webxr/geometry/view_geometry"
require_relative "webxr/geometry/view"
require_relative "webxr/geometry/viewport"
require_relative "webxr/geometry/visibility_mask"

# Raw Camera Access
require_relative "webxr/raw_camera/camera"

# Body and Expression Tracking
require_relative "webxr/body/body_space"
require_relative "webxr/body/body"
require_relative "webxr/expression_tracking/expressions"

# Input
require_relative "webxr/input/input_source"
require_relative "webxr/input/input_source_array"
require_relative "webxr/input/gamepad"
require_relative "webxr/input/gamepad_button"
require_relative "webxr/input/haptic_actuator"

# Layers
require_relative "webxr/layers/layer"
require_relative "webxr/layers/composition_layer"
require_relative "webxr/layers/projection_layer"
require_relative "webxr/layers/quad_layer"
require_relative "webxr/layers/cylinder_layer"
require_relative "webxr/layers/equirect_layer"
require_relative "webxr/layers/cube_layer"
require_relative "webxr/layers/fisheye_layer"
require_relative "webxr/layers/webgl_layer"
require_relative "webxr/layers/sub_image"
require_relative "webxr/layers/webgl_binding"
require_relative "webxr/layers/webgl_sub_image"
require_relative "webxr/layers/media_binding"
require_relative "webxr/layers/gpu_binding"
require_relative "webxr/layers/gpu_sub_image"

# Events
require_relative "webxr/events/session_event"
require_relative "webxr/events/input_source_event"
require_relative "webxr/events/reference_space_event"
require_relative "webxr/events/visibility_mask_change_event"
require_relative "webxr/events/layer_event"

# DOM Overlay
require_relative "webxr/dom/overlay"
require_relative "webxr/dom/overlay_state"
require_relative "webxr/dom/overlay_event"

# Hand Tracking
require_relative "webxr/hand/joint_space"
require_relative "webxr/hand/joint_pose"
require_relative "webxr/hand/joint_data"
require_relative "webxr/hand/hand"

# AR Features
require_relative "webxr/ar/ray"
require_relative "webxr/ar/anchor"
require_relative "webxr/ar/hit_test_source"
require_relative "webxr/ar/hit_test_result"

# Image and Marker Tracking, Plane Detection, and Real World Geometry
require_relative "webxr/image_tracking/result"
require_relative "webxr/marker_tracking/marker"
require_relative "webxr/marker_tracking/result"
require_relative "webxr/plane_detection/plane"
require_relative "webxr/plane_detection/plane_set"
require_relative "webxr/real_world/mesh"
require_relative "webxr/real_world/mesh_set"

# Depth Sensing
require_relative "webxr/depth/information"
require_relative "webxr/depth/cpu_information"
require_relative "webxr/depth/webgl_information"
require_relative "webxr/depth/gpu_information"

# Lighting Estimation
require_relative "webxr/lighting/probe"
require_relative "webxr/lighting/estimate"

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

    # Convert a block to a JS function for browser APIs such as addEventListener.
    # Unlike a plain block, it can wait for promises, e.g. to request a session, and
    # exceptions are logged to the browser console instead of aborting the Ruby VM.
    # @return [JS::Object] Keep it to unregister the function later
    def callback(&block)
      Interop.callback(&block)
    end
  end
end
