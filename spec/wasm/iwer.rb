# frozen_string_literal: true

# Runs the gem against an implementation of WebXR that was written independently of it.

require "stringio"

DEVICE = JS.global[:device]

def with_session(mode, **options)
  session = WebXR.system.request_session(mode, **options)
  # Frames only run once there is a layer to render to
  session.update_render_state(base_layer: WebXR::WebGLLayer.new(session, fake_gl))
  yield session, session.request_reference_space("local")
ensure
  session&.end_session
end

def fake_gl
  JS.eval(<<~JS)
    const methods = { canvas: { width: 200, height: 100, style: {} }, drawingBufferWidth: 200, drawingBufferHeight: 100, getParameter: () => [0, 0, 0, 0], getProgramParameter: () => true };
    return new Proxy(methods, { get: (target, name) => target[name] ?? (/^[A-Z_\\d]+$/.test(name) ? 1 : async () => {}) });
  JS
end

test("session attributes") do
  assert_equal true, WebXR.system.session_supported?("immersive-vr")
  with_session("immersive-ar", optional_features: ["hand-tracking"]) do |session, _space|
    assert_equal true, session.enabled_features.include?("hand-tracking")
    assert_equal "alpha-blend", session.environment_blend_mode
    assert_equal "visible", session.visibility_state
    assert_equal true, session.supported_frame_rates.include?(90.0)
  end
end

test("rendering with the helpers") do
  views = []
  manager = WebXR::Helpers::SessionManager.new
  manager.start_vr do |session, space|
    renderer = WebXR::Helpers::RenderingHelper.new(session, fake_gl, space)
    renderer.setup_layer
    renderer.run_frame_loop(clear_color: [0, 0, 0, 1]) do |_time, _frame, view, viewport|
      views << [view.eye, viewport.to_a, view.projection_matrix.size]
      session.end_session if views.size == 2
    end
  end
  assert_equal [["left", [0, 0, 100, 100], 16], ["right", [100, 0, 100, 100], 16]], views
  assert_equal false, manager.active?
end

test("controllers") do
  with_session("immersive-vr") do |session, space|
    selected = []
    session.on(:select) { |event| selected << [event.handedness, event.pose(space).class] }
    controller = DEVICE[:controllers][:right]
    controller.updateAxes("thumbstick", 0.5, -0.25)
    controller.updateButtonValue("trigger", 1)
    input = WebXR::Helpers::InputHelper.new(session, space)
    wait_until { input.right_controller&.gamepad&.trigger&.pressed? }
    states = input.button_states(input.right_controller)
    assert_equal({ pressed: true, touched: true, value: 1.0 }, states[:trigger])
    assert_equal [0.5, -0.25], states[:thumbstick].values_at(:x, :y)
    controller.updateButtonValue("trigger", 0)
    wait_until { selected.any? }
    assert_equal [["right", WebXR::Pose]], selected
  end
end

test("replacing the reference space of the helpers moves the user") do
  with_session("immersive-vr") do |session, space|
    renderer = WebXR::Helpers::RenderingHelper.new(session, fake_gl, space)
    renderer.setup_layer
    input = WebXR::Helpers::InputHelper.new(session, space)
    positions = nil
    renderer.run_frame_loop do |_time, frame, view, _viewport|
      source = input.right_controller
      positions = [view.transform.position[:z], input.pose_for(source, frame).position[:z]] if source
    end
    wait_until { positions }
    before = positions
    offset = WebXR::RigidTransform.new(position: { z: 2 })
    renderer.reference_space = input.reference_space = space.with_origin_offset(offset)
    wait_until { positions != before }
    assert_equal [-2.0, -2.0], positions.zip(before).map { |after, previous| (after - previous).round(3) }
  end
end

test("button presses are reported once") do
  controller = DEVICE[:controllers][:right]
  controller.updateButtonValue("a-button", 1)
  with_session("immersive-vr") do |session, space|
    input = WebXR::Helpers::InputHelper.new(session, space)
    presses = []
    frames = 0
    session.each_frame do
      frames += 1
      input.each_button_press { |source, index| presses << [source.handedness, index] }
    end
    set = lambda do |button, value|
      controller.updateButtonValue(button, value)
      seen = frames
      wait_until { frames > seen + 3 }
    end
    # The A button is already held when the controller appears
    wait_until { input.right_controller && frames > 3 }
    set.call("b-button", 1)
    assert_equal [["right", 5]], presses
    set.call("a-button", 0)
    set.call("a-button", 1)
    set.call("trigger", 1)
    assert_equal [["right", 5], ["right", 4], ["right", 0]], presses
  end
ensure
  %w[a-button b-button trigger].each { |button| controller.updateButtonValue(button, 0) }
end

test("InputHelper callbacks and controller lookup") do
  with_session("immersive-vr") do |session, space|
    input = WebXR::Helpers::InputHelper.new(session, space)
    wait_until { input.left_controller && input.right_controller }
    handedness = []
    input.each_controller { |source| handedness << source.handedness }
    assert_equal %w[left right], handedness.sort
    assert_equal input.left_controller, input.primary_controller
    assert_equal session.input_sources.to_a.last, session.input_sources.last

    events = []
    input.on_select { |source, event, pose| events << [event.type, source.handedness, pose.class] }
    input.on_squeeze { |source, event, _pose| events << [event.type, source.handedness, event.grip_pose(space).class] }
    { "trigger" => 1, "squeeze" => 2 }.each do |button, count|
      DEVICE[:controllers][:left].updateButtonValue(button, 1)
      wait_until { input.left_controller.gamepad.buttons.any?(&:active?) }
      with_frame(session) { nil }
      DEVICE[:controllers][:left].updateButtonValue(button, 0)
      wait_until { events.size == count }
    end
    assert_equal [["select", "left", WebXR::Pose], ["squeeze", "left", WebXR::Pose]], events
    poses = with_frame(session) do |frame|
      [input.pose_for(input.left_controller, frame), input.grip_pose_for(input.left_controller, frame)]
    end
    assert_equal [WebXR::Pose, WebXR::Pose], poses.map(&:class)
  end
end

test("SessionManager starts AR and inline sessions") do
  manager = WebXR::Helpers::SessionManager.new
  assert_equal true, manager.supports?("immersive-ar")
  modes = []
  manager.start_ar do |session, space|
    layer = WebXR::WebGLLayer.new(session, fake_gl)
    session.update_render_state(base_layer: layer, depth_far: 50.0)
    with_frame(session) { nil }
    assert_equal [layer, 50.0], [session.render_state.base_layer, session.render_state.depth_far]
    modes << [session.mode, session.interaction_mode, space.class]
    session.end_session
  end
  manager.start_inline do |session, space|
    modes << [session.mode, space.class]
    session.end_session
  end
  assert_equal [["immersive-ar", "world-space", WebXR::ReferenceSpace], ["inline", WebXR::ReferenceSpace]], modes
end

test("hands") do
  DEVICE[:primaryInputMode] = "hand"
  with_session("immersive-vr", required_features: ["hand-tracking"]) do |session, space|
    input = WebXR::Helpers::InputHelper.new(session, space)
    pinches = []
    [0, 1].each do |value|
      DEVICE[:hands][:right].updatePinchValue(value)
      3.times { with_frame(session) { nil } }
      pinches << with_frame(session) { |frame| input.pinching?(session.input_sources.right, frame) }
    end
    assert_equal [false, true], pinches

    joints, wrist = with_frame(session) do |frame|
      hand = session.input_sources.right.hand
      [frame.hand_joints(hand, space), frame.joint_pose(hand["wrist"], space)]
    end
    assert_equal WebXR::Hand::JOINTS, joints.keys
    # iwer rounds the two results differently
    assert_equal wrist.matrix.map { |value| value.round(4) }, joints["wrist"].matrix.map { |value| value.round(4) }
    assert_equal wrist.radius, joints["wrist"].radius
  end
ensure
  DEVICE[:primaryInputMode] = "controller"
end

test("hit testing and anchors") do
  with_session("immersive-ar", required_features: %w[hit-test anchors]) do |session, space|
    source = session.request_hit_test_source(space: session.request_reference_space("viewer"), offset_ray: nil)
    with_frame(session) { nil }
    anchor = position = nil
    session.request_animation_frame do |_time, frame|
      hit = frame.hit_test_results(source).first
      position = hit.pose(space).position
      anchor = frame.create_anchor(hit.pose(space).transform, space)
    end
    wait_until { anchor }
    tracked, pose = with_frame(session) { |frame| [frame.tracked_anchors, frame.pose(anchor.anchor_space, space)] }
    assert_equal true, tracked.include?(anchor)
    assert_equal position, pose.position
    anchor.delete
    assert_raises(WebXR::InvalidStateError) { anchor.anchor_space }
    source.cancel
  end
end

test("reading an expired frame raises InvalidStateError") do
  with_session("immersive-ar", required_features: %w[anchors plane-detection]) do |session, _space|
    frame = with_frame(session) { |current| current }
    assert_equal false, frame.active?
    assert_raises(WebXR::InvalidStateError) { frame.tracked_anchors }
    assert_raises(WebXR::InvalidStateError) { frame.detected_planes }
  end
end

test("ending a session that is already ending") do
  with_session("immersive-vr") do |session, _space|
    # Unlike the emulator, browsers refuse to end a session twice, and take a while to end it
    JS.eval(<<~JS).apply(session.js)
      return (session) => {
        const end = session.end;
        let ending = false;
        session.end = async () => {
          if (ending) throw new DOMException("XRSession has already ended.", "InvalidStateError");
          ending = true;
          await new Promise((resolve) => setTimeout(resolve, 20));
          return end.call(session);
        };
      };
    JS
    results = []
    errors = capture_console_errors do
      2.times { JS.global.setTimeout(WebXR.callback { results << [session.end_session, session.ended?] }, 0) }
      sleep_ms(60)
    end
    assert_equal [[], [[nil, true], [nil, true]]], [errors, results]
  end
end

test("frames of input events expire too") do
  with_session("immersive-vr") do |session, space|
    results = nil
    session.on(:selectstart) do |event|
      frame = event.frame
      before = [frame.active?, frame.animation_frame?, event.pose(space).class]
      viewer_pose_error = assert_raises(WebXR::InvalidStateError) { frame.viewer_pose(space) }
      sleep_ms(5)
      error = assert_raises(WebXR::InvalidStateError) { event.pose(space) }
      results = [before, frame.active?, *[viewer_pose_error, error].map { |e| e.message.include?("waits for the browser") }]
    end
    wait_until { session.input_sources.right }
    DEVICE[:controllers][:right].updateButtonValue("trigger", 1)
    wait_until { results }
    DEVICE[:controllers][:right].updateButtonValue("trigger", 0)
    assert_equal [[true, false, WebXR::Pose], false, false, true], results
  end
end

test("using a frame after waiting explains the error") do
  with_session("immersive-vr") do |session, space|
    error = nil
    animation_loop = session.each_frame do |_time, frame|
      next if error

      frame.viewer_pose(space)
      sleep_ms(5)
      error ||= assert_raises(WebXR::InvalidStateError) { frame.viewer_pose(space) }
    end
    wait_until { error }
    animation_loop.stop
    assert_equal true, error.message.include?("until its block returns or waits for the browser")
  end
end

test("planes and meshes") do
  with_session("immersive-ar", required_features: %w[plane-detection mesh-detection]) do |session, space|
    planes, meshes, planes_later, plane_pose = with_frame(session) do |frame|
      [frame.detected_planes.to_a, frame.detected_meshes.to_a, frame.detected_planes.to_a,
       frame.pose(frame.detected_planes.first.plane_space, space)]
    end
    assert_equal [%w[horizontal table]], planes.map { |plane| [plane.orientation, plane.semantic_label] }
    assert_equal [[-1.0, 0.0, 1.0], [1.0, 0.0, 1.0], [0.0, 0.0, -1.0]],
                 planes.first.polygon.map { |point| point.values_at(:x, :y, :z) }
    assert_equal planes, planes_later
    assert_equal(-1.0, plane_pose.position[:z])
    assert_equal [0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.5], meshes.first.vertices
    assert_equal [0, 1, 2], meshes.first.indices
  end
end

test("CPU depth sensing") do
  depth_sensing = { usage_preference: ["cpu-optimized"], data_format_preference: ["float32"] }
  with_session("immersive-ar", required_features: ["depth-sensing"], depth_sensing:) do |session, space|
    depth = nil
    meters = with_frame(session) do |frame|
      depth = frame.depth_information(frame.viewer_pose(space).left_view)
      depth.depth_in_meters(0.5, 0.5)
    end
    assert_equal WebXR::Depth::CPUInformation, depth.class
    assert_equal 1.5, meters
    assert_equal %w[cpu-optimized float32], [session.depth_usage, session.depth_data_format]
  end
end

test("the VM survives garbage collection while a session is running") do
  frames = 0
  poses = []
  WebXR::Helpers::SessionManager.new.start_vr do |session, space|
    renderer = WebXR::Helpers::RenderingHelper.new(session, fake_gl, space)
    renderer.setup_layer
    renderer.run_frame_loop do |_time, frame, view, _viewport|
      next unless view.left?

      frames += 1
      GC.start if (frames % 10).zero?
      poses << frame.viewer_pose(space).position
      session.end_session if frames == 200
    end
  end
  assert_equal 200, frames
  assert_equal 1, poses.uniq.size
end

test("reference space offsets and visibility changes") do
  with_session("immersive-vr") do |session, space|
    offset = space.with_origin_offset(WebXR::RigidTransform.new(position: { y: 1 }))
    near, far = with_frame(session) { |frame| [space, offset].map { |origin| frame.viewer_pose(origin).position[:y] } }
    assert_equal 1.0, (near - far).round(5)

    states = []
    session.on(:visibilitychange) { states << session.visibility_state }
    DEVICE.updateVisibilityState("hidden")
    wait_until { states.size == 1 }
    DEVICE.updateVisibilityState("visible")
    wait_until { states.size == 2 }
    assert_equal %w[hidden visible], states
  end
end

test("features missing in the browser") do
  with_session("immersive-vr") do |session, _space|
    error = assert_raises(WebXR::NotSupportedError) { with_frame(session, &:image_tracking_results) }
    assert_equal "getImageTrackingResults is not supported by this browser", error.message
  end
  error = assert_raises(WebXR::NotSupportedError) { WebXR::AR::Ray.new }
  assert_equal "XRRay is not supported by this browser", error.message
end

test("input sources changing during a session") do
  with_session("immersive-vr") do |session, _space|
    wait_until { session.input_sources.size == 2 }
    changes = []
    session.on(:inputsourceschange) do |event|
      changes << [event.added, event.removed].map { |sources| sources.map(&:handedness) }
    end
    DEVICE[:controllers][:left][:connected] = false
    wait_until { changes.size == 1 }
    assert_equal [nil, "right"], [session.input_sources.left&.handedness, session.input_sources.right.handedness]
    DEVICE[:controllers][:left][:connected] = true
    wait_until { changes.size == 2 }
    assert_equal [[[], ["left"]], [["left"], []]], changes
  end
end

test("gamepads and haptics") do
  with_session("immersive-vr") do |session, space|
    wait_until { session.input_sources.right }
    source = session.input_sources.right
    assert_equal true, source.tracked_pointer?
    assert_equal "meta-quest-touch-plus", source.profiles.first
    grip, ray = with_frame(session) do |frame|
      [source.grip_space, source.target_ray_space].map { |tracked| frame.pose(tracked, space).class }
    end
    assert_equal [WebXR::Pose, WebXR::Pose], [grip, ray]

    gamepad = source.gamepad
    assert_equal ["xr-standard", 4], [gamepad.mapping, gamepad.axes.size]
    assert_equal [0.0], gamepad.buttons.map(&:value).uniq
    assert_equal [nil, 0.0], [gamepad.button(99), gamepad.axis(99)]

    actuator = gamepad.haptic_actuators.first || gamepad.vibration_actuator
    assert_equal true, actuator.pulse(0.5, 10) == true
    assert_equal "complete", actuator.play_effect("dual-rumble", duration: 10, strong_magnitude: 1.0).to_s
    assert_equal "complete", actuator.reset.to_s
    assert_raises(WebXR::NotSupportedError) { actuator.play_effect("unknown") }
  end
end

test("a pulse does not have to block the frame") do
  with_session("immersive-vr") do |session, space|
    wait_until { session.input_sources.right }
    pose, value = with_frame(session) do |frame|
      actuator = session.input_sources.right.gamepad.haptic_actuators.first
      # The emulator ends every pulse at once, unlike a real controller
      actuator.js[:pulse] = JS.eval("return (value, duration) => new Promise((resolve) => setTimeout(resolve, duration))")
      value = actuator.pulse(0.5, 50, wait: false)
      [frame.viewer_pose(space), value]
    end
    assert_equal [WebXR::ViewerPose, nil], [pose.class, value]
  end
end

test("hand joints one by one") do
  DEVICE[:primaryInputMode] = "hand"
  with_session("immersive-vr", required_features: ["hand-tracking"], hand_tracking: { frequency_hint: "high" }) do |session, space|
    wait_until { session.input_sources.left }
    hand = session.input_sources.left.hand
    fingers = %i[thumb index_finger middle_finger ring_finger pinky_finger]
    assert_equal [4, 5, 5, 5, 5], fingers.map { |finger| hand.public_send(finger).size }
    assert_equal WebXR::Hand::JOINTS, [hand.wrist, *fingers.flat_map { |finger| hand.public_send(finger) }].map(&:joint_name)
    assert_equal WebXR::Hand::JOINTS, hand.to_a.map(&:joint_name)
    assert_equal WebXR::Hand::JOINTS.grep(/tip/), hand.finger_tips.map(&:joint_name)
    assert_equal [nil, nil], [hand[25], hand[nil]]

    transforms = JS.global[:Float32Array].new(5 * 16)
    radii = JS.global[:Float32Array].new(5)
    filled, expected = with_frame(session) do |frame|
      [frame.fill_poses(hand.finger_tips, space, transforms) && frame.fill_joint_radii(hand.finger_tips, radii),
       frame.hand_joints(hand, space)["thumb-tip"]]
    end
    assert_equal true, filled
    assert_equal expected.radius, radii[0].to_f
    assert_equal expected.matrix, Array.new(16) { |index| transforms[index].to_f }
  end
ensure
  DEVICE[:primaryInputMode] = "controller"
end

test("persistent anchors") do
  with_session("immersive-ar", required_features: %w[hit-test anchors]) do |session, space|
    source = session.request_hit_test_source(space: session.request_reference_space("viewer"))
    with_frame(session) { nil }
    anchor = nil
    session.request_animation_frame do |_time, frame|
      anchor = frame.hit_test_results(source).first.create_anchor
    end
    wait_until { anchor }
    uuid = anchor.request_persistent_handle
    assert_equal [uuid], session.persistent_anchors
    assert_equal anchor, session.restore_persistent_anchor(uuid)
    pose = with_frame(session) { |frame| frame.pose(anchor.anchor_space, space) }
    assert_equal(-1.0, pose.position[:z])
    session.delete_persistent_anchor(uuid)
    assert_equal [], session.persistent_anchors
    assert_raises(WebXR::InvalidStateError) { session.restore_persistent_anchor(uuid) }
  end
end

test("transient input hit testing") do
  with_session("immersive-ar", required_features: ["hit-test"]) do |session, _space|
    source = session.request_hit_test_source_for_transient_input(profile: "generic-touchscreen")
    assert_equal [], with_frame(session) { |frame| frame.hit_test_results_for_transient_input(source) }
    source.cancel
    assert_raises(WebXR::InvalidStateError) do
      with_frame(session) { |frame| frame.hit_test_results_for_transient_input(source) }
    end
  end
end

test("frame rates") do
  with_session("immersive-vr") do |session, _space|
    changed = []
    session.on(:frameratechange) { |event| changed << [event.type, event.session.frame_rate] }
    session.update_target_frame_rate(120)
    assert_equal [["frameratechange", 120.0]], changed
    assert_raises(WebXR::InvalidStateError) { session.update_target_frame_rate(1) }
  end
end

test("offered sessions start when the user accepts") do
  session = nil
  offer = WebXR.callback { session = WebXR.system.offer_session("immersive-vr", optional_features: ["hand-tracking"]) }
  JS.global.setTimeout(offer, 0)
  sleep_ms(5)
  assert_equal nil, session
  wait_until do
    DEVICE.grantOfferedSession
    session
  end
  assert_equal ["immersive-vr", true], [session.mode, session.enabled_features.include?("hand-tracking")]
  session.end_session
end

# Runs examples/<name>.rb as run_ruby.html does, and returns what it printed once the session has ended.
def run_example(name)
  JS.global[:document][:getElementById] = JS.eval("return (gl) => () => ({ getContext: () => gl })").apply(fake_gl)
  original = $stdout
  $stdout = output = StringIO.new
  done = false
  example = WebXR.callback do
    eval(File.read("/webxr/examples/#{name}.rb"), TOPLEVEL_BINDING.dup, "#{name}.rb")
  ensure
    done = true
  end
  errors = capture_console_errors do
    JS.global.setTimeout(example, 0)
    wait_until { DEVICE[:activeSession] != nil }
    yield output
    DEVICE[:activeSession].end.await if DEVICE[:activeSession] != nil
    wait_until { done }
  end
  assert_equal [], errors
  output.string
ensure
  $stdout = original
end

test("example basic_vr") do
  output = run_example("basic_vr") { |printed| wait_until { printed.string.include?("Rendering started") } }
  assert_equal true, output.include?("VR session started: immersive-vr")
  assert_equal true, output.include?("VR session ended")
end

test("example cubes") do
  output = run_example("cubes") do |printed|
    wait_until { DEVICE[:activeSession][:inputSources][:length].to_i == 2 }
    sleep_ms(20)
    DEVICE[:controllers][:right].updateButtonValue("trigger", 1)
    sleep_ms(20)
    DEVICE[:controllers][:right].updateButtonValue("trigger", 0)
    wait_until { printed.string.include?("2 cubes") }
  end
  assert_equal true, output.end_with?("Session ended\n")
end

test("example controller_input") do
  controller = DEVICE[:controllers][:right]
  output = run_example("controller_input") do |printed|
    controller.updateAxes("thumbstick", 1, 0)
    wait_until { printed.string.include?("right thumbstick: [1.0, 0.0]") }
    %w[trigger squeeze].zip(["Select from right", "Squeeze from right"]) do |button, message|
      controller.updateButtonValue(button, 1)
      sleep_ms(20)
      controller.updateButtonValue(button, 0)
      wait_until { printed.string.include?(message) }
    end
  end
  assert_equal true, output.end_with?("Session ended\n")
ensure
  controller.updateAxes("thumbstick", 0, 0)
end

test("example hand_tracking") do
  DEVICE[:primaryInputMode] = "hand"
  output = run_example("hand_tracking") do |printed|
    [[1, "right hand pinched"], [0, "right hand released"]].each do |value, message|
      DEVICE[:hands][:right].updatePinchValue(value)
      wait_until { printed.string.include?(message) }
    end
  end
  assert_equal true, output.end_with?("Session ended\n")
ensure
  DEVICE[:primaryInputMode] = "controller"
end

test("example ar_hit_test") do
  output = run_example("ar_hit_test") do |printed|
    # The example may still be setting up when the trigger is pulled
    wait_until do
      DEVICE[:controllers][:right].updateButtonValue("trigger", 1)
      sleep_ms(20)
      DEVICE[:controllers][:right].updateButtonValue("trigger", 0)
      sleep_ms(20)
      printed.string.include?("Placed a cube at")
    end
  end
  assert_equal true, output.include?("Session ended\n")
end

finish
