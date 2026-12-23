# frozen_string_literal: true

require_relative "support/js"
require "webxr"

RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.shared_context_metadata_behavior = :apply_to_host_groups
  config.filter_run_when_matching :focus
  config.example_status_persistence_file_path = "spec/examples.txt"
  config.disable_monkey_patching!
  config.warnings = true
  config.order = :random
  Kernel.srand config.seed

  config.before(:each) do
    WebXR::System.reset_instance!
  end
end

# Helper methods for creating mock objects
module MockHelpers
  def mock_xr_system(available: true)
    if available
      xr = JS::Object.new({
        "isSessionSupported" => ->(mode) { true },
        "requestSession" => ->(mode, options) { mock_session(mode) },
        "addEventListener" => ->(event, callback) { },
        "removeEventListener" => ->(event, callback) { }
      })
      JS.global["navigator"]["xr"] = xr
    else
      JS.global["navigator"]["xr"] = JS::Object.new(:undefined)
    end
  end

  def mock_session(_mode = "immersive-vr")
    JS::Object.new({
      "visibilityState" => "visible",
      "frameRate" => 90.0,
      "supportedFrameRates" => JS::Object.new([72.0, 90.0]),
      "renderState" => mock_render_state,
      "inputSources" => JS::Object.new([]),
      "trackedSources" => JS::Object.new([]),
      "enabledFeatures" => JS::Object.new(["local-floor"]),
      "isSystemKeyboardSupported" => false,
      "environmentBlendMode" => "opaque",
      "interactionMode" => "world-space",
      "domOverlayState" => JS::Object.new({ "type" => "screen" }),
      "depthUsage" => "cpu-optimized",
      "depthDataFormat" => "float32",
      "depthType" => "smooth",
      "depthActive" => true,
      "preferredReflectionFormat" => "srgba8",
      "maxRenderLayers" => 16,
      "persistentAnchors" => JS::Object.new(["anchor-1"]),
      "updateRenderState" => ->(options) { },
      "updateTargetFrameRate" => ->(rate) { },
      "pauseDepthSensing" => -> { },
      "resumeDepthSensing" => -> { },
      "requestReferenceSpace" => ->(type) { mock_reference_space(type) },
      "requestHitTestSource" => ->(options) { mock_hit_test_source },
      "requestHitTestSourceForTransientInput" => ->(options) { mock_transient_hit_test_source },
      "restorePersistentAnchor" => ->(uuid) { mock_anchor },
      "deletePersistentAnchor" => ->(uuid) { },
      "requestLightProbe" => ->(options) { mock_light_probe },
      "getImageTrackability" => -> {
        JS::Object.new(["trackable", "untrackable"])
      },
      "initiateRoomCapture" => -> { },
      "requestAnimationFrame" => ->(callback) { 1 },
      "cancelAnimationFrame" => ->(handle) { },
      "end" => -> { },
      "addEventListener" => ->(event, callback) { },
      "removeEventListener" => ->(event, callback) { }
    })
  end

  def mock_render_state
    JS::Object.new({
      "depthNear" => 0.1,
      "depthFar" => 1000.0,
      "inlineVerticalFieldOfView" => nil,
      "baseLayer" => nil,
      "layers" => nil,
      "passthroughFullyObscured" => false
    })
  end

  def mock_reference_space(type = "local-floor")
    JS::Object.new({
      "getOffsetReferenceSpace" => ->(transform) { mock_reference_space(type) },
      "addEventListener" => ->(event, callback) { },
      "removeEventListener" => ->(event, callback) { },
      "boundsGeometry" => type == "bounded-floor" ? mock_bounds_geometry : nil
    })
  end

  def mock_bounds_geometry
    JS::Object.new([
      JS::Object.new({ "x" => -2.0, "y" => 0.0, "z" => -2.0, "w" => 1.0 }),
      JS::Object.new({ "x" => 2.0, "y" => 0.0, "z" => -2.0, "w" => 1.0 }),
      JS::Object.new({ "x" => 2.0, "y" => 0.0, "z" => 2.0, "w" => 1.0 }),
      JS::Object.new({ "x" => -2.0, "y" => 0.0, "z" => 2.0, "w" => 1.0 })
    ])
  end

  def mock_frame
    JS::Object.new({
      "session" => mock_session,
      "predictedDisplayTime" => 16.67,
      "getViewerPose" => ->(space) { mock_viewer_pose },
      "getPose" => ->(space, base) { mock_pose },
      "getJointPose" => ->(joint, base) { mock_pose },
      "fillPoses" => ->(spaces, base, transforms = nil) { true },
      "fillJointRadii" => ->(joints, radii) { true },
      "getHitTestResults" => ->(source) { JS::Object.new([]) },
      "getHitTestResultsForTransientInput" => ->(source) { JS::Object.new([]) },
      "createAnchor" => ->(pose, space) { mock_anchor },
      "trackedAnchors" => mock_set([mock_anchor]),
      "getLightEstimate" => ->(probe) { mock_light_estimate },
      "getDepthInformation" => ->(view) { mock_cpu_depth_information },
      "getImageTrackingResults" => -> {
        JS::Object.new([mock_image_tracking_result])
      },
      "detectedPlanes" => mock_plane_set,
      "detectedMeshes" => mock_mesh_set,
      "body" => mock_body,
      "expressions" => mock_expressions
    })
  end

  def mock_viewer_pose
    JS::Object.new({
      "transform" => JS::MockXRRigidTransform.new,
      "emulatedPosition" => false,
      "linearVelocity" => nil,
      "angularVelocity" => nil,
      "views" => JS::Object.new([
        mock_view("left"),
        mock_view("right")
      ])
    })
  end

  def mock_pose
    JS::Object.new({
      "transform" => JS::MockXRRigidTransform.new,
      "emulatedPosition" => false,
      "linearVelocity" => nil,
      "angularVelocity" => nil
    })
  end

  def mock_view(eye = "left")
    JS::Object.new({
      "eye" => eye,
      "projectionMatrix" => JS::Object.new(JS::MockXRRigidTransform::IDENTITY),
      "transform" => JS::MockXRRigidTransform.new,
      "index" => 0,
      "camera" => JS::Object.new({ "width" => 640, "height" => 480 }),
      "isFirstPersonObserver" => false,
      "visibilityMask" => JS::Object.new({
        "vertices" => JS::Object.new([0.0, 0.5]),
        "indices" => JS::Object.new([0])
      }),
      "recommendedViewportScale" => 1.0,
      "requestViewportScale" => ->(scale) { }
    })
  end

  def mock_anchor
    JS::Object.new({
      "anchorSpace" => JS::Object.new({}),
      "delete" => -> { },
      "requestPersistentHandle" => -> { "anchor-1" }
    })
  end

  def mock_hit_test_source
    JS::Object.new({ "cancel" => -> { } })
  end

  def mock_transient_hit_test_source
    JS::Object.new({ "cancel" => -> { } })
  end

  def mock_light_probe
    JS::Object.new({
      "reflectionFormat" => "srgba8",
      "probeSpace" => JS::Object.new({}),
      "addEventListener" => ->(event, callback) { },
      "removeEventListener" => ->(event, callback) { }
    })
  end

  def mock_light_estimate
    JS::Object.new({
      "sphericalHarmonicsCoefficients" => JS::Object.new([0.25, 0.5]),
      "primaryLightDirection" => JS::Object.new({ "x" => 0.0, "y" => 1.0, "z" => 0.0, "w" => 0.0 }),
      "primaryLightIntensity" => JS::Object.new({ "x" => 1.0, "y" => 1.0, "z" => 1.0, "w" => 1.0 })
    })
  end

  def mock_cpu_depth_information
    JS::Object.new({
      "width" => 320,
      "height" => 240,
      "data" => JS::Object.new({}),
      "rawValueToMeters" => 1.0,
      "normDepthBufferFromNormView" => JS::MockXRRigidTransform.new,
      "getDepthInMeters" => ->(x, y) { 1.25 }
    })
  end

  def mock_input_source(handedness: "right", mode: "tracked-pointer")
    JS::Object.new({
      "handedness" => handedness,
      "targetRayMode" => mode,
      "targetRaySpace" => JS::Object.new({}),
      "skipRendering" => false,
      "gripSpace" => JS::Object.new({}),
      "profiles" => JS::Object.new(["oculus-touch-v3"]),
      "gamepad" => mock_gamepad,
      "hand" => nil
    })
  end

  def mock_gamepad
    JS::Object.new({
      "id" => "Oculus Touch (Right)",
      "index" => 0,
      "connected" => true,
      "mapping" => "xr-standard",
      "axes" => JS::Object.new([0.0, 0.0, 0.0, 0.0]),
      "buttons" => JS::Object.new([
        mock_button,
        mock_button,
        mock_button,
        mock_button
      ]),
      "vibrationActuator" => mock_haptic_actuator,
      "hapticActuators" => JS::Object.new([mock_haptic_actuator])
    })
  end

  def mock_button(pressed: false, touched: false, value: 0.0)
    JS::Object.new({
      "pressed" => pressed,
      "touched" => touched,
      "value" => value
    })
  end

  def mock_haptic_actuator
    JS::Object.new({
      "type" => "dual-rumble",
      "playEffect" => ->(effect_type, params) { "complete" },
      "pulse" => ->(value, duration) { true },
      "reset" => -> { "complete" },
      "playPCM" => ->(sound) { true }
    })
  end

  def mock_image_tracking_result
    JS::Object.new({
      "imageSpace" => JS::Object.new({}),
      "index" => 0,
      "trackingState" => "tracked",
      "measuredWidthInMeters" => 0.25
    })
  end

  def mock_set(items)
    JS::Object.new({ "size" => items.size, "values" => -> { items } })
  end

  def mock_plane_set
    mock_set([mock_plane])
  end

  def mock_plane
    JS::Object.new({
      "planeSpace" => JS::Object.new({}),
      "polygon" => JS::Object.new([
        JS::Object.new({ "x" => 0.0, "y" => 0.0, "z" => 0.0, "w" => 1.0 })
      ]),
      "orientation" => "horizontal",
      "lastChangedTime" => 10.0,
      "semanticLabel" => "floor"
    })
  end

  def mock_mesh_set
    mock_set([mock_mesh])
  end

  def mock_mesh
    JS::Object.new({
      "meshSpace" => JS::Object.new({}),
      "vertices" => JS::Object.new([0.0, 1.0, 2.0]),
      "indices" => JS::Object.new([0, 1, 2]),
      "lastChangedTime" => 12.0,
      "semanticLabel" => "wall"
    })
  end

  def mock_body
    joints = {}
    WebXR::Body::JOINTS.each do |name|
      joints[name] = mock_body_space(name)
    end

    JS::Object.new({
      "size" => WebXR::Body::JOINT_COUNT,
      "get" => ->(name) { joints[name.to_s] }
    })
  end

  def mock_hand
    joints = WebXR::Hand::JOINTS.to_h { |name| [name, mock_joint_space(name)] }

    JS::Object.new({
      "size" => 25,
      "get" => ->(name) { joints[name.to_s] },
      "values" => -> { joints.values }
    })
  end

  def mock_joint_space(name = "wrist")
    JS::Object.new({ "jointName" => name })
  end

  def mock_body_space(name = "hips")
    JS::Object.new({ "jointName" => name })
  end

  def mock_expressions
    values = WebXR::Expression::ALL.each_with_object({}) { |name, hash| hash[name] = 0.0 }
    values[WebXR::Expression::JAW_DROP] = 0.75

    JS::Object.new({
      "size" => WebXR::Expression::ALL.length,
      "get" => ->(name) { values.fetch(name.to_s, :undefined) }
    })
  end
end

RSpec.configure do |config|
  config.include MockHelpers
end
