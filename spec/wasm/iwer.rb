# frozen_string_literal: true

# Runs the gem against an implementation of WebXR that was written independently of it.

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
    const methods = { canvas: { width: 200, height: 100, style: {} }, getParameter: () => [0, 0, 0, 0] };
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
    source.cancel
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

finish
