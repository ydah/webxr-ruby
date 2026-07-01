# frozen_string_literal: true

# Mock the JS module for testing outside of ruby.wasm
module JS
  class Object
    def initialize(props = {})
      @props = props
    end

    def [](key)
      @props[key.to_s] || (key.respond_to?(:to_sym) ? @props[key.to_sym] : nil)
    end

    def []=(key, value)
      @props[key.to_s] = value
    end

    def call(method, *args)
      if @props.key?(method.to_s)
        result = @props[method.to_s]
        result.is_a?(Proc) ? result.call(*args) : result
      end
    end

    def nil?
      false
    end

    def to_s
      @props[:toString]&.call || @props.to_s
    end

    def to_f
      @props[:valueOf]&.call&.to_f || 0.0
    end

    def to_i
      @props[:valueOf]&.call&.to_i || 0
    end

    def to_a
      @props[:toArray]&.call || []
    end
  end

  class << self
    attr_accessor :global_mock

    def global
      @global_mock ||= create_default_global
    end

    def eval(code)
      case code
      when "({})"
        Object.new({})
      when "[]"
        Object.new({ "length" => 0, "push" => ->(item) { } })
      else
        Object.new({})
      end
    end

    def await(promise)
      promise
    end

    private

    def create_default_global
      Object.new({
        "navigator" => Object.new({
          "xr" => nil # WebXR not available by default in tests
        }),
        "window" => Object.new({}),
        "document" => Object.new({}),
        "DOMPointReadOnly" => MockDOMPointReadOnly,
        "XRRigidTransform" => MockXRRigidTransform,
        "XRWebGLLayer" => MockXRWebGLLayer,
        "XRWebGLBinding" => MockXRWebGLBinding,
        "XRGPUBinding" => MockXRGPUBinding,
        "XRMediaBinding" => MockXRMediaBinding
      })
    end
  end

  # Mock classes
  class MockDOMPointReadOnly
    def self.new(x = 0, y = 0, z = 0, w = 1)
      Object.new({
        "x" => x,
        "y" => y,
        "z" => z,
        "w" => w
      })
    end
  end

  class MockXRRigidTransform
    def self.new(position = nil, orientation = nil)
      pos = position || Object.new({ "x" => 0, "y" => 0, "z" => 0, "w" => 1 })
      ori = orientation || Object.new({ "x" => 0, "y" => 0, "z" => 0, "w" => 1 })

      Object.new({
        "position" => pos,
        "orientation" => ori,
        "matrix" => Object.new({
          "length" => 16,
          "toArray" => -> { Array.new(16, 0.0).tap { |a| a[0] = a[5] = a[10] = a[15] = 1.0 } }
        }),
        "inverse" => -> { MockXRRigidTransform.new(pos, ori) }
      })
    end
  end

  class MockXRWebGLLayer
    def self.new(session, context, options = nil)
      Object.new({
        "antialias" => options&.[](:antialias) || true,
        "ignoreDepthValues" => options&.[](:ignoreDepthValues) || false,
        "fixedFoveation" => nil,
        "framebuffer" => Object.new({}),
        "framebufferWidth" => 1920,
        "framebufferHeight" => 1080,
        "getViewport" => ->(view) {
          Object.new({ "x" => 0, "y" => 0, "width" => 960, "height" => 1080 })
        }
      })
    end

    def self.getNativeFramebufferScaleFactor(session)
      1.0
    end
  end

  class MockXRWebGLBinding
    def self.new(session, context)
      Object.new({
        "nativeProjectionScaleFactor" => 1.0,
        "createProjectionLayer" => ->(options) { MockLayer.projection },
        "createQuadLayer" => ->(options) { MockLayer.quad },
        "createCylinderLayer" => ->(options) { MockLayer.cylinder },
        "createEquirectLayer" => ->(options) { MockLayer.equirect },
        "createCubeLayer" => ->(options) { MockLayer.cube },
        "getSubImage" => ->(layer, frame, eye) { MockLayer.webgl_sub_image },
        "getViewSubImage" => ->(layer, view) { MockLayer.webgl_sub_image },
        "getReflectionCubeMap" => ->(probe) { Object.new({}) },
        "getCameraImage" => ->(camera) { Object.new({}) },
        "getDepthInformation" => ->(view) { MockLayer.webgl_depth_information },
        "foveateBoundTexture" => ->(target, fixed_foveation) { }
      })
    end
  end

  class MockXRGPUBinding
    def self.new(session, device)
      Object.new({
        "nativeProjectionScaleFactor" => 1.0,
        "usesDepthValues" => true,
        "createProjectionLayer" => ->(options) { MockLayer.projection },
        "createQuadLayer" => ->(options) { MockLayer.quad },
        "createCylinderLayer" => ->(options) { MockLayer.cylinder },
        "createEquirectLayer" => ->(options) { MockLayer.equirect },
        "createCubeLayer" => ->(options) { MockLayer.cube },
        "getSubImage" => ->(layer, frame, eye) { MockLayer.gpu_sub_image },
        "getViewSubImage" => ->(layer, view) { MockLayer.gpu_sub_image },
        "getPreferredColorFormat" => -> { "bgra8unorm" }
      })
    end
  end

  class MockXRMediaBinding
    def self.new(session)
      Object.new({
        "createQuadLayer" => ->(media, options) { MockLayer.quad },
        "createCylinderLayer" => ->(media, options) { MockLayer.cylinder },
        "createEquirectLayer" => ->(media, options) { MockLayer.equirect }
      })
    end
  end

  class MockLayer
    def self.projection
      layer("XRProjectionLayer", {
        "textureWidth" => 1024,
        "textureHeight" => 1024,
        "textureArrayLength" => 2,
        "ignoreDepthValues" => false,
        "deltaPose" => JS::MockXRRigidTransform.new
      })
    end

    def self.quad
      layer("XRQuadLayer", {
        "space" => Object.new({}),
        "transform" => MockXRRigidTransform.new,
        "width" => 1.0,
        "height" => 0.5
      })
    end

    def self.cylinder
      layer("XRCylinderLayer", {
        "radius" => 2.0,
        "centralAngle" => 1.57,
        "aspectRatio" => 1.5
      })
    end

    def self.equirect
      layer("XREquirectLayer", {
        "radius" => 3.0,
        "centralHorizontalAngle" => 3.14,
        "upperVerticalAngle" => 1.0,
        "lowerVerticalAngle" => -1.0
      })
    end

    def self.cube
      layer("XRCubeLayer", {
        "space" => Object.new({}),
        "orientation" => Object.new({ "x" => 0, "y" => 0, "z" => 0, "w" => 1 })
      })
    end

    def self.webgl_sub_image
      Object.new({
        "viewport" => Object.new({ "x" => 0, "y" => 0, "width" => 320, "height" => 240 }),
        "colorTexture" => Object.new({}),
        "depthStencilTexture" => Object.new({}),
        "motionVectorTexture" => nil,
        "imageIndex" => 0,
        "colorTextureWidth" => 320,
        "colorTextureHeight" => 240,
        "depthStencilTextureWidth" => 160,
        "depthStencilTextureHeight" => 120
      })
    end

    def self.gpu_sub_image
      Object.new({
        "viewport" => Object.new({ "x" => 0, "y" => 0, "width" => 320, "height" => 240 }),
        "colorTexture" => Object.new({}),
        "depthStencilTexture" => Object.new({}),
        "motionVectorTexture" => Object.new({}),
        "getViewDescriptor" => -> {
          Object.new({ "dimension" => "2d", "arrayLayerCount" => 1 })
        }
      })
    end

    def self.webgl_depth_information
      Object.new({
        "width" => 640,
        "height" => 480,
        "texture" => Object.new({}),
        "textureType" => "texture",
        "imageIndex" => 0,
        "rawValueToMeters" => 1.0,
        "getDepthInMeters" => ->(x, y) { 0.75 }
      })
    end

    def self.layer(name, props)
      Object.new({
        "constructor" => Object.new({ "name" => name }),
        "layout" => "stereo",
        "blendTextureSourceAlpha" => false,
        "forceMonoPresentation" => false,
        "opacity" => 1.0,
        "mipLevels" => 1,
        "quality" => "default",
        "chromaticAberrationCorrection" => true,
        "fixedFoveation" => 0.5,
        "needsRedraw" => true,
        "destroy" => -> { },
        "addEventListener" => ->(event, callback) { },
        "removeEventListener" => ->(event, callback) { }
      }.merge(props))
    end
  end
end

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
      JS.global["navigator"]["xr"] = nil
    end
  end

  def mock_session(mode = "immersive-vr")
    JS::Object.new({
      "mode" => mode,
      "visibilityState" => "visible",
      "frameRate" => 90.0,
      "supportedFrameRates" => JS::Object.new({ "length" => 2, "0" => 72.0, "1" => 90.0 }),
      "renderState" => mock_render_state,
      "inputSources" => JS::Object.new({ "length" => 0 }),
      "trackedSources" => JS::Object.new({ "length" => 0 }),
      "enabledFeatures" => JS::Object.new({ "length" => 1, "0" => "local-floor" }),
      "isSystemKeyboardSupported" => false,
      "environmentBlendMode" => "opaque",
      "interactionMode" => "world-space",
      "ended" => false,
      "domOverlayState" => JS::Object.new({ "type" => "screen" }),
      "depthUsage" => "cpu-optimized",
      "depthDataFormat" => "float32",
      "depthType" => "smooth",
      "depthActive" => true,
      "preferredReflectionFormat" => "srgba8",
      "maxRenderLayers" => 16,
      "persistentAnchors" => JS::Object.new({ "length" => 1, "0" => "anchor-1" }),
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
        JS::Object.new({ "length" => 2, "0" => "trackable", "1" => "untrackable" })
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
    JS::Object.new({
      "length" => 4,
      "0" => JS::Object.new({ "x" => -2.0, "y" => 0.0, "z" => -2.0, "w" => 1.0 }),
      "1" => JS::Object.new({ "x" => 2.0, "y" => 0.0, "z" => -2.0, "w" => 1.0 }),
      "2" => JS::Object.new({ "x" => 2.0, "y" => 0.0, "z" => 2.0, "w" => 1.0 }),
      "3" => JS::Object.new({ "x" => -2.0, "y" => 0.0, "z" => 2.0, "w" => 1.0 })
    })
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
      "getHitTestResults" => ->(source) { JS::Object.new({ "length" => 0 }) },
      "getHitTestResultsForTransientInput" => ->(source) { JS::Object.new({ "length" => 0 }) },
      "createAnchor" => ->(pose, space) { mock_anchor },
      "trackedAnchors" => JS::Object.new({ "forEach" => ->(callback) { } }),
      "getLightEstimate" => ->(probe) { mock_light_estimate },
      "getDepthInformation" => ->(view) { mock_cpu_depth_information },
      "getImageTrackingResults" => -> {
        JS::Object.new({ "length" => 1, "0" => mock_image_tracking_result })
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
      "views" => JS::Object.new({
        "length" => 2,
        "0" => mock_view("left"),
        "1" => mock_view("right")
      })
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
      "projectionMatrix" => JS::Object.new({
        "length" => 16,
        "toArray" => -> { Array.new(16, 0.0) }
      }),
      "transform" => JS::MockXRRigidTransform.new,
      "index" => 0,
      "camera" => JS::Object.new({ "width" => 640, "height" => 480 }),
      "isFirstPersonObserver" => false,
      "visibilityMask" => JS::Object.new({
        "vertices" => JS::Object.new({
          "length" => 1,
          "0" => JS::Object.new({ "x" => 0.0, "y" => 0.0, "z" => 0.0, "w" => 1.0 })
        }),
        "indices" => JS::Object.new({ "length" => 1, "0" => 0 })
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
      "sphericalHarmonicsCoefficients" => JS::Object.new({ "length" => 2, "0" => 0.1, "1" => 0.2 }),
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
      "profiles" => JS::Object.new({ "length" => 1, "0" => "oculus-touch-v3" }),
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
      "axes" => JS::Object.new({ "length" => 4, "0" => 0.0, "1" => 0.0, "2" => 0.0, "3" => 0.0 }),
      "buttons" => JS::Object.new({
        "length" => 4,
        "0" => mock_button,
        "1" => mock_button,
        "2" => mock_button,
        "3" => mock_button
      }),
      "vibrationActuator" => mock_haptic_actuator,
      "hapticActuators" => JS::Object.new({ "length" => 1, "0" => mock_haptic_actuator })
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

  def mock_plane_set
    JS::Object.new({
      "size" => 1,
      "forEach" => ->(callback) { callback.call(mock_plane) }
    })
  end

  def mock_plane
    JS::Object.new({
      "planeSpace" => JS::Object.new({}),
      "polygon" => JS::Object.new({
        "length" => 1,
        "0" => JS::Object.new({ "x" => 0.0, "y" => 0.0, "z" => 0.0, "w" => 1.0 })
      }),
      "orientation" => "horizontal",
      "lastChangedTime" => 10.0,
      "semanticLabel" => "floor"
    })
  end

  def mock_mesh_set
    JS::Object.new({
      "size" => 1,
      "forEach" => ->(callback) { callback.call(mock_mesh) }
    })
  end

  def mock_mesh
    JS::Object.new({
      "meshSpace" => JS::Object.new({}),
      "vertices" => JS::Object.new({ "length" => 3, "0" => 0.0, "1" => 1.0, "2" => 2.0 }),
      "indices" => JS::Object.new({ "length" => 3, "0" => 0, "1" => 1, "2" => 2 }),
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
      "get" => ->(name) { joints[name] }
    })
  end

  def mock_body_space(name = "hips")
    JS::Object.new({ "jointName" => name })
  end

  def mock_expressions
    values = WebXR::Expression::ALL.each_with_object({}) { |name, hash| hash[name] = 0.0 }
    values[WebXR::Expression::JAW_DROP] = 0.75

    JS::Object.new({
      "size" => WebXR::Expression::ALL.length,
      "get" => ->(name) { values[name] }
    })
  end
end

RSpec.configure do |config|
  config.include MockHelpers
end
