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

test("exceptions that cannot be formatted are logged") do
  error_class = Class.new(StandardError) { def detailed_message(...) = raise(LoadError, "cannot load such url") }
  errors = capture_console_errors do
    JS.global.setTimeout(WebXR.callback { raise error_class, "original message" }, 0)
    sleep_ms(5)
  end
  assert_equal [true], errors.map { |message| message.match?(/original message\n\tfrom eval_async/) }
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

test("a NoMethodError in a synchronously called callback is logged") do
  messages = capture_console_errors do
    JS.eval("return (callback) => callback()").apply(WebXR.callback { nil.unknown })
  end
  assert_equal 1, messages.size
  assert_equal true, messages.first.match?(/undefined method ['`]unknown' for nil/)
end

def objects_retained
  GC.start
  before = ObjectSpace.count_objects[:T_DATA]
  yield
  GC.start
  ObjectSpace.count_objects[:T_DATA] - before
end

test("callbacks do not retain their arguments") do
  callback = WebXR.callback { |*| nil }
  growth = objects_retained do
    JS.eval("return (callback) => { for (let i = 0; i < 1000; i++) callback({}, {}); }").apply(callback)
  end
  raise "#{growth} objects retained" if growth > 100
end

test("requesting each frame with the same block does not retain objects") do
  session = new_session
  count = 0
  step = lambda do |_time, _frame|
    count += 1
    session.request_animation_frame(&step) if count < 300
  end
  growth = objects_retained do
    session.request_animation_frame(&step)
    # Each await of wait_until retains objects as well
    sleep_ms(200) until count == 300
  end
  raise "#{growth} objects retained" if growth > 100
end

test("ended sessions release their callbacks") do
  marker = Class.new
  run_session = proc do
    session = new_session
    used_by_app = marker.new
    frames = 0
    session.on(:select) { used_by_app }
    session.each_frame { |_time, _frame| used_by_app && frames += 1 }
    session.request_animation_frame { |_time, _frame| used_by_app && frames += 1 }
    sleep_ms(1) until frames >= 2
    session.on(:end) { used_by_app }
    session.end_session
  end
  10.times(&run_session)
  sleep_ms(20)
  GC.start
  alive = ObjectSpace.each_object(marker).count
  # The conservative garbage collector may still find a few on the stack
  raise "#{alive} of 10 sessions are still alive" if alive > 3
end

test("spaces, light probes and layers release their handlers") do
  marker = Class.new
  calls = 0
  fire = lambda do |target, event|
    JS.eval("return (target, event) => setTimeout(() => target.dispatchEvent(new Event(event)), 0)").apply(target.js, event)
  end
  run_session = proc do
    session = new_session(required_features: ["layers"])
    used_by_app = marker.new
    space = session.request_reference_space("local")
    offset = space.with_origin_offset(WebXR::RigidTransform.new(position: { y: 1 }))
    layer = WebXR::WebGLBinding.new(session, JS.eval("return {}"))
                 .create_quad_layer(space:, view_pixel_width: 1, view_pixel_height: 1)
    before = calls
    [space, offset].each { |target| target.on_reset { used_by_app && calls += 1 } }
    probe = session.request_light_probe
    probe.on_reflection_change { used_by_app && calls += 1 }
    layer.on_redraw { used_by_app && calls += 1 }
    layer.on_redraw = proc { used_by_app }
    [space, offset].each { |target| fire.call(target, "reset") }
    fire.call(layer, "redraw")
    fire.call(probe, "reflectionchange")
    wait_until { calls == before + 4 }
    session.end_session
  end
  10.times(&run_session)
  sleep_ms(20)
  GC.start
  alive = ObjectSpace.each_object(marker).count
  raise "#{alive} of 10 sessions are still alive" if alive > 3
end

test("image trackability has a different name in Chromium") do
  %w[getImageTrackability getTrackedImageScores].each do |name|
    session = WebXR::Session.new(JS.eval("return Object.assign(new EventTarget(), { #{name}: async () => ['trackable', 'untrackable'] })"))
    assert_equal %w[trackable untrackable], session.image_trackability
  end
  error = assert_raises(WebXR::NotSupportedError) { WebXR::Session.new(JS.eval("return new EventTarget()")).image_trackability }
  assert_equal "getImageTrackability is not supported by this browser", error.message
end

test("destroyed layers are released before the session ends") do
  session = new_session(required_features: ["layers"])
  space = session.request_reference_space("local")
  binding = WebXR::WebGLBinding.new(session, JS.eval("return {}"))
  use_layer = proc do
    layer = binding.create_quad_layer(space:, view_pixel_width: 1, view_pixel_height: 1)
    layer.on_redraw { layer }
    layer.on_redraw = proc { layer }
    layer.destroy
  end
  GC.start
  before = ObjectSpace.each_object(WebXR::QuadLayer).count
  20.times(&use_layer)
  GC.start
  alive = ObjectSpace.each_object(WebXR::QuadLayer).count - before
  session.end_session
  raise "#{alive} of 20 layers are still alive" if alive > 3
end

test("blocks requested for a single frame are released") do
  session = new_session
  marker = Class.new
  count = 0
  step = lambda do
    used_by_app = marker.new
    session.request_animation_frame { |_time, _frame| used_by_app && (count += 1) < 50 && step.call }
  end
  step.call
  sleep_ms(20) until count == 50
  GC.start
  alive = ObjectSpace.each_object(marker).count
  raise "#{alive} of 50 blocks are still alive" if alive > 5
end

test("waiting in a block where ruby.wasm can corrupt the result logs a warning") do
  warnings = JS.eval("const warnings = []; globalThis.originalWarn = console.warn; console.warn = (message) => warnings.push(message); return warnings")
  begin
    2.times { [1].map { WebXR.system.session_supported?("inline") } }
    [1].each { WebXR.system.session_supported?("inline") }
    { a: 1 }.each { WebXR.system.session_supported?("inline") }
  ensure
    JS.eval("console.warn = globalThis.originalWarn")
  end
  # Older versions do not tell the class of the methods in a backtrace
  expected = RUBY_VERSION >= "3.4" ? 1 : 0
  assert_equal expected, warnings[:length].to_i
  assert_equal expected == 1, warnings[0].to_s.include?("in the block of Array#map can corrupt the result")
end

test("SessionManager explains why WebXR is missing") do
  JS.eval("globalThis.savedXR = navigator.xr; Object.defineProperty(navigator, 'xr', { value: undefined, configurable: true, writable: true })")
  WebXR::System.reset_instance!
  messages = []
  [false, true].each do |secure|
    JS.global[:isSecureContext] = secure
    error = assert_raises(WebXR::NotSupportedError) { WebXR::Helpers::SessionManager.new.start_vr }
    messages << error.message
  end
  assert_equal ["WebXR is not available: the page must be loaded over HTTPS or from localhost",
                "WebXR is not available in this browser"], messages
ensure
  JS.eval("Object.defineProperty(navigator, 'xr', { value: globalThis.savedXR, configurable: true, writable: true })")
  WebXR::System.reset_instance!
end

test("collections yield the same values when left early") do
  sources = new_session.input_sources
  hand = sources.first.hand
  assert_equal [sources[0]], sources.first(1)
  assert_equal true, sources.include?(sources[0])
  assert_equal "wrist", hand.first[0]
  assert_equal hand["thumb-tip"], hand.find { |name, _joint| name == "thumb-tip" }[1]
  assert_equal true, hand.any? { |name, _joint| name == "thumb-tip" }
end

test("transform multiplication matches applying the transforms in turn") do
  half = Math.sqrt(0.5)
  turn = WebXR::RigidTransform.new(position: { x: 1 }, orientation: { y: half, w: half })
  move = WebXR::RigidTransform.new(position: { z: -2 }, orientation: { x: half, w: half })
  point = { x: 0.25, y: 0.5, z: 0.75 }
  expected = turn.transform_point(move.transform_point(point))
  actual = (turn * move).transform_point(point)
  expected.each { |axis, value| raise "#{axis}: #{value} != #{actual[axis]}" unless (value - actual[axis]).abs < 1e-6 }

  product = (turn * move).orientation_array.map { |value| value.round(6) }
  assert_equal [0.5, 0.5, -0.5, 0.5], product

  identity = turn * turn.inverse
  assert_equal [0.0, 0.0, 0.0], identity.position_array.map { |value| value.round(6).abs }
end

test("RigidTransform.new fills in coordinates and reports invalid ones") do
  assert_equal [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 1.0]], WebXR::RigidTransform.new.then { |t| [t.position_array, t.orientation_array] }
  assert_equal [0.0, 2.5, 0.0], WebXR::RigidTransform.new(position: { y: 2.5, z: nil }).position_array
  assert_equal [0.0, 1.0, 0.0, 0.0], WebXR::RigidTransform.new(orientation: { y: 2, w: 0 }).orientation_array
  assert_raises(WebXR::Error) { WebXR::RigidTransform.new(position: { x: 1, w: 2 }) }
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

  # Only the two finger tips have to be tracked
  pinching = lambda do |untracked|
    source.hand[untracked].js[:transform] = nil
    with_frame(session) { |frame| input.pinching?(source, frame, threshold: 0.05) }
  end
  assert_equal [true, false], [pinching.call("pinky-finger-tip"), pinching.call("thumb-tip")]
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

test("on_redraw= handlers can wait and raise") do
  layer = WebXR::QuadLayer.new(JS.eval(<<~JS))
    const target = new EventTarget();
    target.fire = () => setTimeout(() => target.onredraw?.(Object.assign(new Event("redraw"), { layer: target })), 0);
    return target;
  JS
  layers = []
  layer.on_redraw = lambda do |event|
    sleep_ms(1)
    layers << event.layer
    raise "boom"
  end
  errors = capture_console_errors do
    layer.js.call(:fire)
    wait_until { layers.any? }
    sleep_ms(1)
  end
  assert_equal [[WebXR::Layer], true], [layers.map(&:class), errors.first.include?("boom")]
  assert_equal layer.js, layers.first.js
  layer.on_redraw = nil
  layer.js.call(:fire)
  sleep_ms(5)
  assert_equal 1, layers.size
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

# The emulators have no body, face or image tracking, so these only check the conversion from JS values.
test("body and expression tracking, image tracking") do
  frame = WebXR::Frame.new(JS.eval(<<~JS))
    const joints = new Map([["hips", { jointName: "hips" }], ["head", { jointName: "head" }]]);
    const expressions = new Map([["jaw_drop", 0.5], ["lips_toward", 0]]);
    const result = { imageSpace: {}, index: 0, trackingState: "tracked", measuredWidthInMeters: 0.25 };
    return { body: joints, expressions, getImageTrackingResults: () => [result] };
  JS
  assert_equal [2, %w[hips head]], [frame.body.size, frame.body.map { |name, _space| name }]
  assert_equal ["head", nil], [frame.body["head"].joint_name, frame.body["left-hand-palm"]]
  assert_equal "hips", frame.body[0].joint_name
  assert_equal({ "jaw_drop" => 0.5, "lips_toward" => 0.0 }, frame.expressions.to_h)
  assert_equal [0.5, nil], [frame.expressions["jaw_drop"], frame.expressions["mouth_left"]]
  image = frame.image_tracking_results.first
  assert_equal [0, "tracked", 0.25], [image.index, image.tracking_state, image.measured_width_in_meters]
  assert_equal WebXR::Space, image.image_space.class
end

test("body joints") do
  session = new_session
  space = session.request_reference_space("local")
  joints, pose = with_frame(session) { |frame| [frame.body_joints(space), frame.pose(frame.body["head"], space)] }
  assert_equal %w[hips head], joints.keys
  assert_equal pose.matrix, joints["head"].matrix
  assert_equal 1.0, joints["head"].distance_to(joints["hips"])

  session.js[:body].call(:get, "hips")[:transform] = JS::Null
  assert_equal nil, with_frame(session) { |frame| frame.body_joints(space) }
  session.js[:body] = JS::Null
  assert_equal nil, with_frame(session) { |frame| frame.body_joints(space) }
end

test("visibility masks, cameras and bounds") do
  view = WebXR::View.new(JS.eval(<<~JS))
    const mask = { vertices: new Float32Array([0, 1, 2, 3]), indices: new Uint32Array([0, 1, 0]) };
    return { eye: "left", index: 0, visibilityMask: mask, camera: { width: 640, height: 480 }, isFirstPersonObserver: false };
  JS
  points = [{ x: 0.0, y: 1.0, z: -1.0, w: 1.0 }, { x: 2.0, y: 3.0, z: -1.0, w: 1.0 }]
  assert_equal [points, [0, 1, 0]], [view.visibility_mask.vertices, view.visibility_mask.indices]
  assert_equal [640, 480], [view.camera.width, view.camera.height]
  assert_equal [false, 0, nil], [view.first_person_observer?, view.index, view.recommended_viewport_scale]

  space = WebXR::BoundedReferenceSpace.new(JS.eval("return { boundsGeometry: [{ x: 1, y: 0, z: -1, w: 1 }] }"))
  assert_equal [{ x: 1.0, y: 0.0, z: -1.0, w: 1.0 }], space.bounds_geometry
end

test("events of reference spaces and DOM overlays") do
  target = JS.global[:EventTarget].new
  dispatch = lambda do |type, properties|
    JS.global.setTimeout(JS.eval("return (target, type, properties) => () => target.dispatchEvent(Object.assign(new Event(type, { cancelable: true }), properties))")
      .apply(target, type, JS.eval("return #{properties}")), 0)
  end
  resets = []
  space = WebXR::ReferenceSpace.new(target)
  space.on_reset { |event| resets << [event.type, event.transform, event.reference_space, event.trusted?] }
  dispatch.("reset", "{ transform: null, referenceSpace: null }")
  wait_until { resets.any? }
  assert_equal ["reset", nil, false], resets.first.values_at(0, 1, 3)
  space.off_reset

  selects = []
  callback = WebXR::DOM.on_before_xr_select(target) do |event|
    event.prevent_default
    selects << [event.type, event.input_source.handedness]
  end
  dispatch.("beforexrselect", '{ inputSource: { handedness: "left" } }')
  wait_until { selects.any? }
  WebXR::DOM.remove_before_xr_select(target, callback)
  dispatch.("beforexrselect", "{}")
  sleep_ms(5)
  assert_equal [%w[beforexrselect left]], selects
end

test("WebGPU binding") do
  JS.eval(<<~JS)
    globalThis.XRGPUBinding = class {
      constructor(session, device) { this.device = device; }
      nativeProjectionScaleFactor = 1.5;
      getPreferredColorFormat() { return "bgra8unorm"; }
      createProjectionLayer(init) { return init; }
      createCylinderLayer(init) { return init; }
      createEquirectLayer(init) { return init; }
      getViewSubImage() {
        return { colorTexture: {}, viewport: { x: 0, y: 0, width: 8, height: 4 }, getViewDescriptor: () => ({ baseArrayLayer: 1 }) };
      }
      getDepthInformation() { return { width: 2, height: 1, rawValueToMeters: 0.5, texture: {} }; }
    };
  JS
  binding = WebXR::GPUBinding.new(new_session, JS.eval("return {}"))
  assert_equal [1.5, "bgra8unorm"], [binding.native_projection_scale_factor, binding.preferred_color_format]
  layer = binding.create_projection_layer(color_format: "bgra8unorm", scale_factor: 0.5)
  assert_equal ["bgra8unorm", 0.5], [layer.js[:colorFormat].to_s, layer.js[:scaleFactor].to_f]
  assert_equal [2.0, 0.5], binding.create_cylinder_layer(radius: 2.0, central_angle: 0.5).then { |it| [it.radius, it.central_angle] }
  equirect = binding.create_equirect_layer(central_horizontal_angle: 3.0)
  equirect.upper_vertical_angle = 1.5
  assert_equal [3.0, 1.5, nil], [equirect.central_horizontal_angle, equirect.upper_vertical_angle, equirect.lower_vertical_angle]
  view = WebXR::View.new(JS.eval("return {}"))
  image = binding.view_sub_image(layer, view)
  assert_equal [[0, 0, 8, 4], 1, nil], [image.viewport.to_a, image.view_descriptor[:baseArrayLayer].to_i, image.depth_stencil_texture]
  depth = binding.depth_information(view)
  assert_equal [WebXR::Depth::GPUInformation, 2, 0.5], [depth.class, depth.width, depth.raw_value_to_meters]
end

test("setters raise the matching WebXR error") do
  layer = WebXR::QuadLayer.new(JS.eval("return { set width(value) { throw new DOMException('destroyed', 'InvalidStateError'); } }"))
  assert_raises(WebXR::InvalidStateError) { layer.width = 1.0 }
end

finish
