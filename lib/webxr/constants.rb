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

  # XR layer layout values
  module LayerLayout
    DEFAULT = "default"
    MONO = "mono"
    STEREO = "stereo"
    STEREO_LEFT_RIGHT = "stereo-left-right"
    STEREO_TOP_BOTTOM = "stereo-top-bottom"
  end

  # Lens models of fisheye layers
  module FisheyeModel
    EQUIDISTANT = "equidistant"
    EQUISOLID = "equisolid"
    POLYNOMIAL = "polynomial"
    OMNIDIRECTIONAL = "omnidirectional"
  end

  # XR layer texture types
  module TextureType
    TEXTURE = "texture"
    TEXTURE_ARRAY = "texture-array"
  end

  # WebXR hit test trackable entity types
  module HitTestTrackableType
    POINT = "point"
    PLANE = "plane"
    MESH = "mesh"
  end

  # XR layer quality values
  module LayerQuality
    DEFAULT = "default"
    TEXT_OPTIMIZED = "text-optimized"
    GRAPHICS_OPTIMIZED = "graphics-optimized"
  end

  # WebXR depth sensing usage preferences
  module DepthUsage
    CPU_OPTIMIZED = "cpu-optimized"
    GPU_OPTIMIZED = "gpu-optimized"
  end

  # WebXR depth data formats
  module DepthDataFormat
    LUMINANCE_ALPHA = "luminance-alpha"
    FLOAT32 = "float32"
    UNSIGNED_SHORT = "unsigned-short"
  end

  # WebXR depth sensing types
  module DepthType
    RAW = "raw"
    SMOOTH = "smooth"
  end

  # WebXR light estimation reflection formats
  module ReflectionFormat
    SRGBA8 = "srgba8"
    RGBA16F = "rgba16f"
  end

  # DOM overlay presentation types
  module DOMOverlayType
    SCREEN = "screen"
    FLOATING = "floating"
    HEAD_LOCKED = "head-locked"
  end

  # WebXR image tracking trackability values
  module ImageTrackability
    UNTRACKABLE = "untrackable"
    TRACKABLE = "trackable"
  end

  # WebXR image tracking states
  module ImageTrackingState
    UNTRACKED = "untracked"
    TRACKED = "tracked"
    EMULATED = "emulated"
  end

  # WebXR plane orientation values
  module PlaneOrientation
    HORIZONTAL = "horizontal"
    VERTICAL = "vertical"
  end

  # WebXR expression tracking expression names
  module Expression
    BROW_LOWERER_LEFT = "brow_lowerer_left"
    BROW_LOWERER_RIGHT = "brow_lowerer_right"
    CHEEK_PUFF_LEFT = "cheek_puff_left"
    CHEEK_PUFF_RIGHT = "cheek_puff_right"
    CHEEK_RAISER_LEFT = "cheek_raiser_left"
    CHEEK_RAISER_RIGHT = "cheek_raiser_right"
    CHEEK_SUCK_LEFT = "cheek_suck_left"
    CHEEK_SUCK_RIGHT = "cheek_suck_right"
    CHIN_RAISER_BOTTOM = "chin_raiser_bottom"
    CHIN_RAISER_TOP = "chin_raiser_top"
    DIMPLER_LEFT = "dimpler_left"
    DIMPLER_RIGHT = "dimpler_right"
    EYES_CLOSED_LEFT = "eyes_closed_left"
    EYES_CLOSED_RIGHT = "eyes_closed_right"
    EYES_LOOK_DOWN_LEFT = "eyes_look_down_left"
    EYES_LOOK_DOWN_RIGHT = "eyes_look_down_right"
    EYES_LOOK_LEFT_LEFT = "eyes_look_left_left"
    EYES_LOOK_LEFT_RIGHT = "eyes_look_left_right"
    EYES_LOOK_RIGHT_LEFT = "eyes_look_right_left"
    EYES_LOOK_RIGHT_RIGHT = "eyes_look_right_right"
    EYES_LOOK_UP_LEFT = "eyes_look_up_left"
    EYES_LOOK_UP_RIGHT = "eyes_look_up_right"
    INNER_BROW_RAISER_LEFT = "inner_brow_raiser_left"
    INNER_BROW_RAISER_RIGHT = "inner_brow_raiser_right"
    JAW_DROP = "jaw_drop"
    JAW_SIDEWAYS_LEFT = "jaw_sideways_left"
    JAW_SIDEWAYS_RIGHT = "jaw_sideways_right"
    JAW_THRUST = "jaw_thrust"
    LID_TIGHTENER_LEFT = "lid_tightener_left"
    LID_TIGHTENER_RIGHT = "lid_tightener_right"
    LIP_CORNER_DEPRESSOR_LEFT = "lip_corner_depressor_left"
    LIP_CORNER_DEPRESSOR_RIGHT = "lip_corner_depressor_right"
    LIP_CORNER_PULLER_LEFT = "lip_corner_puller_left"
    LIP_CORNER_PULLER_RIGHT = "lip_corner_puller_right"
    LIP_FUNNELER_LEFT_BOTTOM = "lip_funneler_left_bottom"
    LIP_FUNNELER_LEFT_TOP = "lip_funneler_left_top"
    LIP_FUNNELER_RIGHT_BOTTOM = "lip_funneler_right_bottom"
    LIP_FUNNELER_RIGHT_TOP = "lip_funneler_right_top"
    LIP_PRESSOR_LEFT = "lip_pressor_left"
    LIP_PRESSOR_RIGHT = "lip_pressor_right"
    LIP_PUCKER_LEFT = "lip_pucker_left"
    LIP_PUCKER_RIGHT = "lip_pucker_right"
    LIP_STRETCHER_LEFT = "lip_stretcher_left"
    LIP_STRETCHER_RIGHT = "lip_stretcher_right"
    LIP_SUCK_LEFT_BOTTOM = "lip_suck_left_bottom"
    LIP_SUCK_LEFT_TOP = "lip_suck_left_top"
    LIP_SUCK_RIGHT_BOTTOM = "lip_suck_right_bottom"
    LIP_SUCK_RIGHT_TOP = "lip_suck_right_top"
    LIP_TIGHTENER_LEFT = "lip_tightener_left"
    LIP_TIGHTENER_RIGHT = "lip_tightener_right"
    LIPS_TOWARD = "lips_toward"
    LOWER_LIP_DEPRESSOR_LEFT = "lower_lip_depressor_left"
    LOWER_LIP_DEPRESSOR_RIGHT = "lower_lip_depressor_right"
    MOUTH_LEFT = "mouth_left"
    MOUTH_RIGHT = "mouth_right"
    NOSE_WRINKLER_LEFT = "nose_wrinkler_left"
    NOSE_WRINKLER_RIGHT = "nose_wrinkler_right"
    OUTER_BROW_RAISER_LEFT = "outer_brow_raiser_left"
    OUTER_BROW_RAISER_RIGHT = "outer_brow_raiser_right"
    UPPER_LID_RAISER_LEFT = "upper_lid_raiser_left"
    UPPER_LID_RAISER_RIGHT = "upper_lid_raiser_right"
    UPPER_LIP_RAISER_LEFT = "upper_lip_raiser_left"
    UPPER_LIP_RAISER_RIGHT = "upper_lip_raiser_right"

    ALL = [
      BROW_LOWERER_LEFT,
      BROW_LOWERER_RIGHT,
      CHEEK_PUFF_LEFT,
      CHEEK_PUFF_RIGHT,
      CHEEK_RAISER_LEFT,
      CHEEK_RAISER_RIGHT,
      CHEEK_SUCK_LEFT,
      CHEEK_SUCK_RIGHT,
      CHIN_RAISER_BOTTOM,
      CHIN_RAISER_TOP,
      DIMPLER_LEFT,
      DIMPLER_RIGHT,
      EYES_CLOSED_LEFT,
      EYES_CLOSED_RIGHT,
      EYES_LOOK_DOWN_LEFT,
      EYES_LOOK_DOWN_RIGHT,
      EYES_LOOK_LEFT_LEFT,
      EYES_LOOK_LEFT_RIGHT,
      EYES_LOOK_RIGHT_LEFT,
      EYES_LOOK_RIGHT_RIGHT,
      EYES_LOOK_UP_LEFT,
      EYES_LOOK_UP_RIGHT,
      INNER_BROW_RAISER_LEFT,
      INNER_BROW_RAISER_RIGHT,
      JAW_DROP,
      JAW_SIDEWAYS_LEFT,
      JAW_SIDEWAYS_RIGHT,
      JAW_THRUST,
      LID_TIGHTENER_LEFT,
      LID_TIGHTENER_RIGHT,
      LIP_CORNER_DEPRESSOR_LEFT,
      LIP_CORNER_DEPRESSOR_RIGHT,
      LIP_CORNER_PULLER_LEFT,
      LIP_CORNER_PULLER_RIGHT,
      LIP_FUNNELER_LEFT_BOTTOM,
      LIP_FUNNELER_LEFT_TOP,
      LIP_FUNNELER_RIGHT_BOTTOM,
      LIP_FUNNELER_RIGHT_TOP,
      LIP_PRESSOR_LEFT,
      LIP_PRESSOR_RIGHT,
      LIP_PUCKER_LEFT,
      LIP_PUCKER_RIGHT,
      LIP_STRETCHER_LEFT,
      LIP_STRETCHER_RIGHT,
      LIP_SUCK_LEFT_BOTTOM,
      LIP_SUCK_LEFT_TOP,
      LIP_SUCK_RIGHT_BOTTOM,
      LIP_SUCK_RIGHT_TOP,
      LIP_TIGHTENER_LEFT,
      LIP_TIGHTENER_RIGHT,
      LIPS_TOWARD,
      LOWER_LIP_DEPRESSOR_LEFT,
      LOWER_LIP_DEPRESSOR_RIGHT,
      MOUTH_LEFT,
      MOUTH_RIGHT,
      NOSE_WRINKLER_LEFT,
      NOSE_WRINKLER_RIGHT,
      OUTER_BROW_RAISER_LEFT,
      OUTER_BROW_RAISER_RIGHT,
      UPPER_LID_RAISER_LEFT,
      UPPER_LID_RAISER_RIGHT,
      UPPER_LIP_RAISER_LEFT,
      UPPER_LIP_RAISER_RIGHT
    ].freeze
  end

  # WebXR body tracking joint names
  module BodyJoint
    HIPS = "hips"
    SPINE_LOWER = "spine-lower"
    SPINE_MIDDLE = "spine-middle"
    SPINE_UPPER = "spine-upper"
    CHEST = "chest"
    NECK = "neck"
    HEAD = "head"
    LEFT_SHOULDER = "left-shoulder"
    LEFT_SCAPULA = "left-scapula"
    LEFT_ARM_UPPER = "left-arm-upper"
    LEFT_ARM_LOWER = "left-arm-lower"
    LEFT_HAND_WRIST_TWIST = "left-hand-wrist-twist"
    RIGHT_SHOULDER = "right-shoulder"
    RIGHT_SCAPULA = "right-scapula"
    RIGHT_ARM_UPPER = "right-arm-upper"
    RIGHT_ARM_LOWER = "right-arm-lower"
    RIGHT_HAND_WRIST_TWIST = "right-hand-wrist-twist"
    LEFT_HAND_PALM = "left-hand-palm"
    LEFT_HAND_WRIST = "left-hand-wrist"
    LEFT_HAND_THUMB_METACARPAL = "left-hand-thumb-metacarpal"
    LEFT_HAND_THUMB_PHALANX_PROXIMAL = "left-hand-thumb-phalanx-proximal"
    LEFT_HAND_THUMB_PHALANX_DISTAL = "left-hand-thumb-phalanx-distal"
    LEFT_HAND_THUMB_TIP = "left-hand-thumb-tip"
    LEFT_HAND_INDEX_METACARPAL = "left-hand-index-metacarpal"
    LEFT_HAND_INDEX_PHALANX_PROXIMAL = "left-hand-index-phalanx-proximal"
    LEFT_HAND_INDEX_PHALANX_INTERMEDIATE = "left-hand-index-phalanx-intermediate"
    LEFT_HAND_INDEX_PHALANX_DISTAL = "left-hand-index-phalanx-distal"
    LEFT_HAND_INDEX_TIP = "left-hand-index-tip"
    LEFT_HAND_MIDDLE_PHALANX_METACARPAL = "left-hand-middle-phalanx-metacarpal"
    LEFT_HAND_MIDDLE_PHALANX_PROXIMAL = "left-hand-middle-phalanx-proximal"
    LEFT_HAND_MIDDLE_PHALANX_INTERMEDIATE = "left-hand-middle-phalanx-intermediate"
    LEFT_HAND_MIDDLE_PHALANX_DISTAL = "left-hand-middle-phalanx-distal"
    LEFT_HAND_MIDDLE_TIP = "left-hand-middle-tip"
    LEFT_HAND_RING_METACARPAL = "left-hand-ring-metacarpal"
    LEFT_HAND_RING_PHALANX_PROXIMAL = "left-hand-ring-phalanx-proximal"
    LEFT_HAND_RING_PHALANX_INTERMEDIATE = "left-hand-ring-phalanx-intermediate"
    LEFT_HAND_RING_PHALANX_DISTAL = "left-hand-ring-phalanx-distal"
    LEFT_HAND_RING_TIP = "left-hand-ring-tip"
    LEFT_HAND_LITTLE_METACARPAL = "left-hand-little-metacarpal"
    LEFT_HAND_LITTLE_PHALANX_PROXIMAL = "left-hand-little-phalanx-proximal"
    LEFT_HAND_LITTLE_PHALANX_INTERMEDIATE = "left-hand-little-phalanx-intermediate"
    LEFT_HAND_LITTLE_PHALANX_DISTAL = "left-hand-little-phalanx-distal"
    LEFT_HAND_LITTLE_TIP = "left-hand-little-tip"
    RIGHT_HAND_PALM = "right-hand-palm"
    RIGHT_HAND_WRIST = "right-hand-wrist"
    RIGHT_HAND_THUMB_METACARPAL = "right-hand-thumb-metacarpal"
    RIGHT_HAND_THUMB_PHALANX_PROXIMAL = "right-hand-thumb-phalanx-proximal"
    RIGHT_HAND_THUMB_PHALANX_DISTAL = "right-hand-thumb-phalanx-distal"
    RIGHT_HAND_THUMB_TIP = "right-hand-thumb-tip"
    RIGHT_HAND_INDEX_METACARPAL = "right-hand-index-metacarpal"
    RIGHT_HAND_INDEX_PHALANX_PROXIMAL = "right-hand-index-phalanx-proximal"
    RIGHT_HAND_INDEX_PHALANX_INTERMEDIATE = "right-hand-index-phalanx-intermediate"
    RIGHT_HAND_INDEX_PHALANX_DISTAL = "right-hand-index-phalanx-distal"
    RIGHT_HAND_INDEX_TIP = "right-hand-index-tip"
    RIGHT_HAND_MIDDLE_METACARPAL = "right-hand-middle-metacarpal"
    RIGHT_HAND_MIDDLE_PHALANX_PROXIMAL = "right-hand-middle-phalanx-proximal"
    RIGHT_HAND_MIDDLE_PHALANX_INTERMEDIATE = "right-hand-middle-phalanx-intermediate"
    RIGHT_HAND_MIDDLE_PHALANX_DISTAL = "right-hand-middle-phalanx-distal"
    RIGHT_HAND_MIDDLE_TIP = "right-hand-middle-tip"
    RIGHT_HAND_RING_METACARPAL = "right-hand-ring-metacarpal"
    RIGHT_HAND_RING_PHALANX_PROXIMAL = "right-hand-ring-phalanx-proximal"
    RIGHT_HAND_RING_PHALANX_INTERMEDIATE = "right-hand-ring-phalanx-intermediate"
    RIGHT_HAND_RING_PHALANX_DISTAL = "right-hand-ring-phalanx-distal"
    RIGHT_HAND_RING_TIP = "right-hand-ring-tip"
    RIGHT_HAND_LITTLE_METACARPAL = "right-hand-little-metacarpal"
    RIGHT_HAND_LITTLE_PHALANX_PROXIMAL = "right-hand-little-phalanx-proximal"
    RIGHT_HAND_LITTLE_PHALANX_INTERMEDIATE = "right-hand-little-phalanx-intermediate"
    RIGHT_HAND_LITTLE_PHALANX_DISTAL = "right-hand-little-phalanx-distal"
    RIGHT_HAND_LITTLE_TIP = "right-hand-little-tip"
    LEFT_UPPER_LEG = "left-upper-leg"
    LEFT_LOWER_LEG = "left-lower-leg"
    LEFT_FOOT_ANKLE_TWIST = "left-foot-ankle-twist"
    LEFT_FOOT_ANKLE = "left-foot-ankle"
    LEFT_FOOT_SUBTALAR = "left-foot-subtalar"
    LEFT_FOOT_TRANSVERSE = "left-foot-transverse"
    LEFT_FOOT_BALL = "left-foot-ball"
    RIGHT_UPPER_LEG = "right-upper-leg"
    RIGHT_LOWER_LEG = "right-lower-leg"
    RIGHT_FOOT_ANKLE_TWIST = "right-foot-ankle-twist"
    RIGHT_FOOT_ANKLE = "right-foot-ankle"
    RIGHT_FOOT_SUBTALAR = "right-foot-subtalar"
    RIGHT_FOOT_TRANSVERSE = "right-foot-transverse"
    RIGHT_FOOT_BALL = "right-foot-ball"

    ALL = [
      HIPS,
      SPINE_LOWER,
      SPINE_MIDDLE,
      SPINE_UPPER,
      CHEST,
      NECK,
      HEAD,
      LEFT_SHOULDER,
      LEFT_SCAPULA,
      LEFT_ARM_UPPER,
      LEFT_ARM_LOWER,
      LEFT_HAND_WRIST_TWIST,
      RIGHT_SHOULDER,
      RIGHT_SCAPULA,
      RIGHT_ARM_UPPER,
      RIGHT_ARM_LOWER,
      RIGHT_HAND_WRIST_TWIST,
      LEFT_HAND_PALM,
      LEFT_HAND_WRIST,
      LEFT_HAND_THUMB_METACARPAL,
      LEFT_HAND_THUMB_PHALANX_PROXIMAL,
      LEFT_HAND_THUMB_PHALANX_DISTAL,
      LEFT_HAND_THUMB_TIP,
      LEFT_HAND_INDEX_METACARPAL,
      LEFT_HAND_INDEX_PHALANX_PROXIMAL,
      LEFT_HAND_INDEX_PHALANX_INTERMEDIATE,
      LEFT_HAND_INDEX_PHALANX_DISTAL,
      LEFT_HAND_INDEX_TIP,
      LEFT_HAND_MIDDLE_PHALANX_METACARPAL,
      LEFT_HAND_MIDDLE_PHALANX_PROXIMAL,
      LEFT_HAND_MIDDLE_PHALANX_INTERMEDIATE,
      LEFT_HAND_MIDDLE_PHALANX_DISTAL,
      LEFT_HAND_MIDDLE_TIP,
      LEFT_HAND_RING_METACARPAL,
      LEFT_HAND_RING_PHALANX_PROXIMAL,
      LEFT_HAND_RING_PHALANX_INTERMEDIATE,
      LEFT_HAND_RING_PHALANX_DISTAL,
      LEFT_HAND_RING_TIP,
      LEFT_HAND_LITTLE_METACARPAL,
      LEFT_HAND_LITTLE_PHALANX_PROXIMAL,
      LEFT_HAND_LITTLE_PHALANX_INTERMEDIATE,
      LEFT_HAND_LITTLE_PHALANX_DISTAL,
      LEFT_HAND_LITTLE_TIP,
      RIGHT_HAND_PALM,
      RIGHT_HAND_WRIST,
      RIGHT_HAND_THUMB_METACARPAL,
      RIGHT_HAND_THUMB_PHALANX_PROXIMAL,
      RIGHT_HAND_THUMB_PHALANX_DISTAL,
      RIGHT_HAND_THUMB_TIP,
      RIGHT_HAND_INDEX_METACARPAL,
      RIGHT_HAND_INDEX_PHALANX_PROXIMAL,
      RIGHT_HAND_INDEX_PHALANX_INTERMEDIATE,
      RIGHT_HAND_INDEX_PHALANX_DISTAL,
      RIGHT_HAND_INDEX_TIP,
      RIGHT_HAND_MIDDLE_METACARPAL,
      RIGHT_HAND_MIDDLE_PHALANX_PROXIMAL,
      RIGHT_HAND_MIDDLE_PHALANX_INTERMEDIATE,
      RIGHT_HAND_MIDDLE_PHALANX_DISTAL,
      RIGHT_HAND_MIDDLE_TIP,
      RIGHT_HAND_RING_METACARPAL,
      RIGHT_HAND_RING_PHALANX_PROXIMAL,
      RIGHT_HAND_RING_PHALANX_INTERMEDIATE,
      RIGHT_HAND_RING_PHALANX_DISTAL,
      RIGHT_HAND_RING_TIP,
      RIGHT_HAND_LITTLE_METACARPAL,
      RIGHT_HAND_LITTLE_PHALANX_PROXIMAL,
      RIGHT_HAND_LITTLE_PHALANX_INTERMEDIATE,
      RIGHT_HAND_LITTLE_PHALANX_DISTAL,
      RIGHT_HAND_LITTLE_TIP,
      LEFT_UPPER_LEG,
      LEFT_LOWER_LEG,
      LEFT_FOOT_ANKLE_TWIST,
      LEFT_FOOT_ANKLE,
      LEFT_FOOT_SUBTALAR,
      LEFT_FOOT_TRANSVERSE,
      LEFT_FOOT_BALL,
      RIGHT_UPPER_LEG,
      RIGHT_LOWER_LEG,
      RIGHT_FOOT_ANKLE_TWIST,
      RIGHT_FOOT_ANKLE,
      RIGHT_FOOT_SUBTALAR,
      RIGHT_FOOT_TRANSVERSE,
      RIGHT_FOOT_BALL
    ].freeze
  end
end
