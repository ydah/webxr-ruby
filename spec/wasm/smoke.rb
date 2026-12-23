# frozen_string_literal: true

# Exercises the gem in the real ruby.wasm runtime, where JS values behave unlike
# their Ruby counterparts: false is truthy, undefined is not nil?, and exceptions
# or fiber switches at the wrong moment abort the VM.

def new_session(**options)
  WebXR.system.request_session("immersive-vr", **options)
end

test("session_supported? converts JS booleans") do
  assert_equal true, WebXR.available?
  assert_equal true, WebXR.system.session_supported?("immersive-vr")
  assert_equal false, WebXR.system.session_supported?("immersive-ar")
end

test("request_session passes nested options to JS") do
  session = new_session(
    required_features: ["local-floor"],
    depth_sensing: { usage_preference: ["cpu-optimized"], match_depth_view: false }
  )
  assert_equal '{"requiredFeatures":["local-floor"],' \
               '"depthSensing":{"usagePreference":["cpu-optimized"],"matchDepthView":false}}',
               JS.global[:JSON].stringify(session.js[:init]).to_s
  assert_equal "immersive-vr", session.mode
end

test("rejected promises raise the matching WebXR error") do
  error = assert_raises(WebXR::NotSupportedError) { WebXR.system.request_session("immersive-ar") }
  assert_equal "NotSupportedError: AR is not supported", error.message
  assert_raises(WebXR::NotSupportedError) { new_session.request_reference_space("unbounded") }
  assert_raises(WebXR::NotSupportedError) { WebXR.system.offer_session("immersive-vr") }
end

test("session attributes convert to Ruby values") do
  session = new_session
  assert_equal false, session.ended?
  assert_equal false, session.system_keyboard_supported?
  assert_equal [72.0, 90.0], session.supported_frame_rates
  assert_equal %w[viewer local], session.enabled_features
  assert_equal nil, session.depth_usage
  assert_equal nil, session.depth_active?
  assert_equal nil, session.dom_overlay_state
  assert_equal nil, session.render_state.base_layer
  assert_equal [], session.persistent_anchors
end

test("render state reflects updates") do
  session = new_session
  session.render_state
  session.update_render_state(depth_near: 0.5)
  assert_equal 0.5, session.render_state.depth_near
end

test("input sources expose gamepad state") do
  source = new_session.input_sources.left
  assert_equal %w[left right], new_session.input_sources.map(&:handedness)
  assert_equal nil, source.grip_space
  assert_equal true, source.gamepad.trigger.pressed?
  assert_equal false, new_session.input_sources.right.gamepad.trigger.pressed?
  assert_equal nil, source.gamepad.squeeze
  assert_equal(-0.25, source.gamepad.thumbstick_y)
  assert_equal 0.0, source.gamepad.axis(9)
  assert_equal false, source.skip_rendering?
end

test("each_frame runs until stopped and yields wrapped frames") do
  session = new_session
  count = 0
  frame = nil
  other = 0
  session.each_frame { other += 1 }
  frames = session.each_frame do |time, current|
    raise "unexpected time" unless time.is_a?(Float)

    frame = current
    count += 1
    frames.stop if count == 3
  end
  wait_until { count == 3 && other > 4 }
  assert_equal 3, count
  assert_equal false, frames.running?
  assert_equal session, frame.session
  assert_equal false, frame.active?
end

test("exceptions in callbacks are logged and do not stop the loop") do
  session = new_session
  count = 0
  messages = capture_console_errors do
    session.each_frame do
      count += 1
      raise "boom" if count == 1
    end
    wait_until { count > 1 }
  end
  session.end_session

  assert_equal 1, messages.size
  assert_equal true, messages.first.include?("boom")
end

test("viewer pose, views and matrices") do
  session = new_session
  space = session.request_reference_space("local")
  view = with_frame(session) do |frame|
    pose = frame.viewer_pose(space)
    assert_equal %w[left right], pose.views.map(&:eye)
    assert_equal 1.5, pose.position[:y]
    assert_equal nil, pose.linear_velocity
    assert_equal false, pose.emulated_position?
    pose.left_view
  end
  assert_equal [1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, -1.0, -1.0, 0.0, 0.0, -0.5, 0.0],
               view.projection_matrix
  assert_equal [0.03125, -1.5, 0.0, 1.0], view.view_matrix.last(4)
  assert_equal view.view_matrix, view.js_view_matrix.to_a.map(&:to_f)
end

test("using an expired frame raises InvalidStateError") do
  session = new_session
  space = session.request_reference_space("local")
  frame = with_frame(session, &:itself)
  assert_raises(WebXR::InvalidStateError) { frame.viewer_pose(space) }
end

test("event handlers can await, and can be removed") do
  session = new_session
  space = session.request_reference_space("local")
  anchors = []
  handler = session.on(:select) do |event|
    assert_equal "right", event.handedness
    assert_equal session, event.session
    anchors << event.frame.create_anchor(event.pose(space).transform, space)
  end
  fire_select = session.js[:fireSelect].bind(session.js)
  JS.global.call(:setTimeout, fire_select, 0)
  wait_until { anchors.size == 1 }

  session.off(:select, handler)
  JS.global.call(:setTimeout, fire_select, 0)
  sleep_ms(10)
  assert_equal 1, anchors.size
end

test("WebXR.callback lets page events request sessions") do
  session = nil
  JS.global.call(:setTimeout, WebXR.callback { session = new_session }, 0)
  wait_until { session }
  assert_equal WebXR::Session, session.class
end

test("awaiting in a synchronously dispatched event is an error, not a crash") do
  session = new_session
  space = session.request_reference_space("local")
  session.on(:select) { session.request_reference_space("local") }
  messages = capture_console_errors { session.js.call(:fireSelect) }
  assert_equal true, messages.first.include?("cannot wait for a promise")
  assert_equal WebXR::ReferenceSpace, space.with_origin_offset(WebXR::RigidTransform.new).class
end

test("anchors are equal across frames") do
  session = new_session
  space = session.request_reference_space("local")
  anchor = nil
  session.request_animation_frame do |_time, frame|
    anchor = frame.create_anchor(WebXR::RigidTransform.new(position: { x: 1 }), space)
  end
  wait_until { anchor }
  tracked = with_frame(session, &:tracked_anchors)
  assert_equal 1, tracked.size
  assert_equal true, tracked.include?(anchor)
end

test("hand joints") do
  session = new_session
  space = session.request_reference_space("local")
  hand = session.input_sources.first.hand
  assert_equal 25, hand.count
  joints, slow = with_frame(session) do |frame|
    [frame.hand_joints(hand, space), hand.to_h { |name, joint| [name, frame.joint_pose(joint, space)] }]
  end
  assert_equal WebXR::Hand::JOINTS, joints.keys
  joints.each do |name, joint|
    assert_equal slow[name].matrix, joint.matrix
    assert_equal slow[name].radius, joint.radius
  end
end

test("hit testing with an offset ray") do
  session = new_session
  space = session.request_reference_space("viewer")
  source = session.request_hit_test_source(
    space: space, entity_types: ["plane"], offset_ray: WebXR::AR::Ray.new(origin: { y: 1 })
  )
  anchor = position = nil
  session.request_animation_frame do |_time, frame|
    hit = frame.hit_test_results(source).first
    position = hit.pose(space).position
    anchor = hit.create_anchor
  end
  wait_until { anchor }
  assert_equal({ x: 0.0, y: 0.0, z: -2.0, w: 1.0 }, position)
  assert_equal WebXR::Space, anchor.anchor_space.class
end

test("rays default to -Z and accept a direction alone") do
  assert_equal [0.0, 0.0, -1.0], WebXR::AR::Ray.new.direction_array
  ray = WebXR::AR::Ray.new(direction: { x: 2, z: 0 })
  assert_equal({ x: 3.0, y: 0.0, z: 0.0 }, ray.point_at(3))
end

test("transform multiplication matches applying the transforms in turn") do
  half = Math.sqrt(0.5)
  turn = WebXR::RigidTransform.new(position: { x: 1 }, orientation: { y: half, w: half })
  move = WebXR::RigidTransform.new(position: { z: -2 }, orientation: { x: half, w: half })
  point = { x: 0.25, y: 0.5, z: 0.75 }
  expected = turn.transform_point(move.transform_point(point))
  actual = (turn * move).transform_point(point)
  expected.each { |axis, value| raise "#{axis}: #{value} != #{actual[axis]}" unless (value - actual[axis]).abs < 1e-6 }

  identity = turn * turn.inverse
  assert_equal [0.0, 0.0, 0.0], identity.position_array.map { |value| value.round(6).abs }
end

test("end_session updates ended? and is idempotent") do
  session = new_session
  ended = []
  session.on(:end) { ended << session.ended? }
  session.end_session
  session.end_session
  assert_equal [true], ended
  assert_equal true, session.ended?
end

test("SessionManager waits for the session to end") do
  manager = WebXR::Helpers::SessionManager.new
  frames = 0
  session = manager.start_vr do |current, _space|
    current.each_frame do
      frames += 1
      current.js.end if frames == 2
    end
  end
  assert_equal 2, frames
  assert_equal true, session.ended?
  assert_equal false, manager.active?
end

test("SessionManager ends the session when the block raises") do
  manager = WebXR::Helpers::SessionManager.new
  session = nil
  assert_raises(ArgumentError) do
    manager.start_vr do |current, _space|
      session = current
      raise ArgumentError
    end
  end
  assert_equal true, session.ended?
end

test("RenderingHelper renders each view into its viewport") do
  session = new_session
  space = session.request_reference_space("local")
  gl = JS.eval(<<~JS)
    const calls = [];
    const record = (name) => (...args) => { calls.push([name, ...args]); };
    return { calls, COLOR_BUFFER_BIT: 0x4000, DEPTH_BUFFER_BIT: 0x100, FRAMEBUFFER: 0x8D40,
             makeXRCompatible: async () => {}, bindFramebuffer: () => {}, clearColor: () => {}, clear: record("clear"), viewport: record("viewport") }
  JS
  renderer = WebXR::Helpers::RenderingHelper.new(session, gl, space)
  layer = renderer.setup_layer(antialias: false)
  assert_equal false, layer.antialias?
  assert_equal 1.5, WebXR::WebGLLayer.native_framebuffer_scale_factor(session)
  eyes = []
  renderer.run_frame_loop(clear_color: [0, 0, 0, 1]) do |_time, _frame, view, _viewport|
    eyes << view.eye
    renderer.stop
  end
  wait_until { eyes.size == 2 }
  assert_equal %w[left right], eyes
  assert_equal '[["clear",16640],["viewport",0,0,100,100],["viewport",100,0,100,100]]',
               JS.global[:JSON].stringify(gl[:calls]).to_s
end

test("InputHelper detects pinches and button states") do
  session = new_session
  space = session.request_reference_space("local")
  input = WebXR::Helpers::InputHelper.new(session, space)
  source = input.left_controller
  assert_equal({ pressed: true, touched: true, value: 0.75 }, input.button_states(source)[:trigger])
  near, far = with_frame(session) do |frame|
    [input.pinching?(source, frame), input.pinching?(source, frame, threshold: 0.05)]
  end
  assert_equal [false, true], [near, far]
end

test("composition layers accept Ruby values and read them back") do
  session = new_session(required_features: ["layers"])
  space = session.request_reference_space("local")
  binding = WebXR::WebGLBinding.new(session, JS.eval("return {}"))
  transform = WebXR::RigidTransform.new(position: { z: -1 })
  size = { view_pixel_width: 64, view_pixel_height: 32 }

  quad = binding.create_quad_layer(space:, transform:, width: 2.0, layout: :mono, is_static: true, **size)
  assert_equal [2.0, 1.0, "mono"], [quad.width, quad.height, quad.layout]
  assert_equal [space, transform], [quad.space, quad.transform]
  quad.transform = WebXR::RigidTransform.new(position: { x: 3 })
  quad.space = space
  quad.opacity = 0.5
  quad.blend_texture_source_alpha = true
  assert_equal [3.0, 0.5, true], [quad.transform.position[:x], quad.opacity, quad.blend_texture_source_alpha?]
  assert_equal false, quad.force_mono_presentation?

  cube = binding.create_cube_layer(space:, **size)
  cube.orientation = { y: 1, w: 0 }
  assert_equal({ x: 0.0, y: 1.0, z: 0.0, w: 0.0 }, cube.orientation)

  assert_raises(WebXR::Error) { binding.create_quad_layer(**size) }

  projection = binding.create_projection_layer(texture_type: "texture-array")
  assert_equal({ width: 128, height: 64 }, projection.texture_size)
  assert_equal nil, projection.fixed_foveation
  projection.fixed_foveation = 0.5
  assert_equal 0.5, projection.fixed_foveation
  assert_equal nil, projection.delta_pose

  session.update_render_state(layers: [projection, quad, cube])
  assert_equal [WebXR::ProjectionLayer, WebXR::QuadLayer, WebXR::CubeLayer], session.render_state.layers.map(&:class)
  assert_equal quad, session.render_state.layers[1]

  image, view_image = with_frame(session) do |frame|
    [binding.sub_image(quad, frame), binding.view_sub_image(projection, frame.viewer_pose(space).right_view)]
  end
  assert_equal [0, 0, 64, 32], image.viewport.to_a
  assert_equal nil, image.depth_stencil_texture
  assert_equal [1, 128, nil], [view_image.image_index, view_image.texture_width, view_image.depth_stencil_texture_width]
end

test("redraw events are delivered to layers") do
  session = new_session
  space = session.request_reference_space("local")
  binding = WebXR::WebGLBinding.new(session, JS.eval("return {}"))
  quad = binding.create_quad_layer(space:, view_pixel_width: 1, view_pixel_height: 1)
  redrawn = []
  quad.on_redraw { |event| redrawn << event.layer }
  JS.global[:setTimeout].apply(quad.js[:fireRedraw].bind(quad.js), 0)
  wait_until { redrawn.any? }
  assert_equal [quad], redrawn
end

test("media layers") do
  session = new_session
  space = session.request_reference_space("local")
  binding = WebXR::MediaBinding.new(session)
  video = JS.eval("return {}")
  layer = binding.create_fisheye_layer(video, space:, lens: { field_of_view: 3.0, radial_distortion: [0.1, 0.2] })
  assert_equal WebXR::FisheyeLayer, layer.class
  assert_equal '{"fieldOfView":3,"radialDistortion":[0.1,0.2]}', JS.global[:JSON].stringify(layer.js[:lens]).to_s
  assert_equal WebXR::EquirectLayer, binding.create_equirect_layer(video, space:, radius: 2.0).class
end

test("light estimation") do
  session = new_session
  probe = session.request_light_probe
  assert_equal WebXR::Space, probe.probe_space.class
  estimate = with_frame(session) { |frame| frame.light_estimate(probe) }
  assert_equal [0.5] * 27, estimate.spherical_harmonics_coefficients
  assert_equal({ x: 0.0, y: 1.0, z: 0.0, w: 0.0 }, estimate.primary_light_direction)
end

test("marker tracking") do
  session = new_session
  assert_equal false, session.marker_tracking_active?
  session.resume_marker_tracking
  assert_equal true, session.marker_tracking_active?
  first = with_frame(session, &:marker_tracking_results)
  second = with_frame(session, &:marker_tracking_results)
  assert_equal %w[tracked emulated], first.map(&:tracking_state)
  assert_equal ["https://example.com", nil], first.map { |result| result.marker.payload_string }
  assert_equal [{ width: 0.25, height: 0.5 }, nil], first.map { |result| result.marker.extent }
  assert_equal WebXR::Space, first.first.marker.marker_space.class
  assert_equal first.map(&:marker), second.map(&:marker)
  session.pause_marker_tracking
  assert_equal [], with_frame(session, &:marker_tracking_results)
end

finish
