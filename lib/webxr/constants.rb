# frozen_string_literal: true

module WebXR
  # XR session mode types
  module SessionMode
    INLINE = "inline"
    IMMERSIVE_VR = "immersive-vr"
    IMMERSIVE_AR = "immersive-ar"
  end

  # Reference space types
  module ReferenceSpaceType
    VIEWER = "viewer"
    LOCAL = "local"
    LOCAL_FLOOR = "local-floor"
    BOUNDED_FLOOR = "bounded-floor"
    UNBOUNDED = "unbounded"
  end

  # Session visibility states
  module VisibilityState
    VISIBLE = "visible"
    VISIBLE_BLURRED = "visible-blurred"
    HIDDEN = "hidden"
  end

  # Controller handedness
  module Handedness
    NONE = "none"
    LEFT = "left"
    RIGHT = "right"
  end

  # Input source target ray modes
  module TargetRayMode
    GAZE = "gaze"
    TRACKED_POINTER = "tracked-pointer"
    SCREEN = "screen"
    TRANSIENT_POINTER = "transient-pointer"
  end

  # Environment blend modes (for AR)
  module EnvironmentBlendMode
    OPAQUE = "opaque"
    ALPHA_BLEND = "alpha-blend"
    ADDITIVE = "additive"
  end

  # Interaction modes
  module InteractionMode
    SCREEN_SPACE = "screen-space"
    WORLD_SPACE = "world-space"
  end

  # Eye types for XRView
  module Eye
    NONE = "none"
    LEFT = "left"
    RIGHT = "right"
  end
end
