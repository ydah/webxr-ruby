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
        "XRWebGLBinding" => MockXRWebGLBinding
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
        "nativeProjectionScaleFactor" => 1.0
      })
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
        "addEventListener" => ->(event, callback) { }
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
      "enabledFeatures" => JS::Object.new({ "length" => 1, "0" => "local-floor" }),
      "isSystemKeyboardSupported" => false,
      "environmentBlendMode" => "opaque",
      "interactionMode" => "world-space",
      "ended" => false,
      "updateRenderState" => ->(options) { },
      "updateTargetFrameRate" => ->(rate) { },
      "requestReferenceSpace" => ->(type) { mock_reference_space(type) },
      "requestAnimationFrame" => ->(callback) { 1 },
      "cancelAnimationFrame" => ->(handle) { },
      "end" => -> { },
      "addEventListener" => ->(event, callback) { }
    })
  end

  def mock_render_state
    JS::Object.new({
      "depthNear" => 0.1,
      "depthFar" => 1000.0,
      "inlineVerticalFieldOfView" => nil,
      "baseLayer" => nil,
      "layers" => nil
    })
  end

  def mock_reference_space(type = "local-floor")
    JS::Object.new({
      "getOffsetReferenceSpace" => ->(transform) { mock_reference_space(type) },
      "addEventListener" => ->(event, callback) { },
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
      "getHitTestResults" => ->(source) { JS::Object.new({ "length" => 0 }) },
      "createAnchor" => ->(pose, space) { mock_anchor },
      "trackedAnchors" => JS::Object.new({ "forEach" => ->(callback) { } }),
      "getLightEstimate" => ->(probe) { nil },
      "getDepthInformation" => ->(view) { nil }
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
      "recommendedViewportScale" => 1.0,
      "requestViewportScale" => ->(scale) { }
    })
  end

  def mock_anchor
    JS::Object.new({
      "anchorSpace" => JS::Object.new({}),
      "delete" => -> { }
    })
  end

  def mock_input_source(handedness: "right", mode: "tracked-pointer")
    JS::Object.new({
      "handedness" => handedness,
      "targetRayMode" => mode,
      "targetRaySpace" => JS::Object.new({}),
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
      })
    })
  end

  def mock_button(pressed: false, touched: false, value: 0.0)
    JS::Object.new({
      "pressed" => pressed,
      "touched" => touched,
      "value" => value
    })
  end
end

RSpec.configure do |config|
  config.include MockHelpers
end
