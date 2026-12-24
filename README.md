<h1 align="center">
  <a href="https://ydah.github.io/webxr-ruby/"><img src="docs/gem.svg" width="80" alt=""></a><br>
  webxr
</h1>

<p align="center">
  <a href="https://rubygems.org/gems/webxr"><img src="https://img.shields.io/gem/v/webxr?style=flat-square&amp;label=gem&amp;color=319e8c&amp;logo=rubygems&amp;logoColor=white" alt="RubyGems version"></a>
  <a href="webxr.gemspec"><img src="https://img.shields.io/badge/Ruby-3.2%2B-cc342d?style=flat-square&amp;logo=ruby&amp;logoColor=white" alt="Ruby &gt;= 3.2.0"></a>
  <a href="https://github.com/ydah/webxr-ruby/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/ydah/webxr-ruby/ci.yml?style=flat-square&amp;branch=main&amp;label=CI" alt="CI status"></a>
</p>

<p align="center">
  <a href="https://ydah.github.io/webxr-ruby/">Website</a> · <a href="https://ydah.github.io/webxr-ruby/demo/">Demo</a> · <a href="https://ydah.github.io/webxr-ruby/reference/">Reference Guide</a> · <a href="#installation">Installation</a> · <a href="#usage">Usage</a>
</p>

WebXR Device API bindings for Ruby. Build VR/AR applications in Ruby using [ruby.wasm](https://github.com/ruby/ruby.wasm).

## Installation

Add this line to your application's Gemfile:

```ruby
gem "webxr"
```

Or install it directly:

```bash
gem install webxr
```

The gem runs inside the browser, so it has to be available to ruby.wasm. Either load the
single-file version, [dist/webxr.rb](dist/webxr.rb), with a script tag, or package the gem into a `.wasm`
file, see below. This page needs no build step:

```html
<!DOCTYPE html>
<script src="https://cdn.jsdelivr.net/npm/@ruby/4.0-wasm-wasi@2.10.1/dist/browser.script.iife.js"></script>
<script type="text/ruby" src="https://cdn.jsdelivr.net/gh/ydah/webxr-ruby@v0.2.0/dist/webxr.rb"></script>
<button id="start">Enter VR</button>
<canvas id="canvas"></canvas>
<script type="text/ruby" data-eval="async">
  require "webxr"

  document = JS.global[:document]
  gl = document.getElementById("canvas").getContext("webgl2")

  document.getElementById("start").addEventListener("click", WebXR.callback do
    WebXR::Helpers::SessionManager.new.start_vr do |session, space|
      renderer = WebXR::Helpers::RenderingHelper.new(session, gl, space)
      renderer.setup_layer
      renderer.run_frame_loop(clear_color: [0.1, 0.2, 0.4, 1]) do |time, frame, view, viewport|
        # Draw your scene for this view
      end
    end
  end)
</script>
```

Replace `main` with a commit hash to pin the version. [examples/cubes.rb](examples/cubes.rb) shows how to
draw with WebGL and react to the controllers.

To package the gem into a `.wasm` file instead, add `gem "ruby_wasm"` to your Gemfile as well. The first
build takes several minutes:

```bash
bundle exec rbwasm build --ruby-version 4.0 --build-profile minimal -o app.wasm
```

Load `app.wasm` like `ruby.wasm` in the example under [Performance](#performance), but replace
`vm.eval(webxr)` with `vm.eval('require "/bundle/setup"')`. The minimal profile leaves out parts of the
standard library, such as `stringio`.

## Requirements

- [ruby.wasm](https://github.com/ruby/ruby.wasm) with Ruby 3.3 or later, preferably 4.0.
  It uses about 250 MB more memory than Ruby 3.4.1, but there, using `break` or `rescue` on every frame
  causes a `SystemStackError` every few seconds, and rescuing an exception now and then can abort the Ruby VM
  after several minutes. Ruby 3.2 raises a `SystemStackError` for a few nested blocks already
- WebXR-compatible browser, e.g. Meta Quest Browser, Chrome or Edge. Firefox and Safari do not support WebXR
- A page loaded over HTTPS or from `localhost`. Browsers hide WebXR from other pages

## Usage

Methods that wait for the browser, such as `session_supported?` and `request_session`, need an async
context: use `<script type="text/ruby" data-eval="async">` or `vm.evalAsync`. Blocks passed to this
gem (`on`, `each_frame`, ...) can call them too. For blocks passed to other browser APIs, use
`WebXR.callback { ... }`. Browsers only start immersive sessions in response to a user action such as a
click, so that is usually where a session is requested.

Do not wait inside the block of `map`, `select`, `reject`, `to_h`, `sum`, `uniq`, `combination`,
`transform_values`, `sub` or `gsub`: in current versions of ruby.wasm, garbage collection can then corrupt
the result or crash the Ruby VM. Use `each` and append to an array instead. With Ruby 3.4 or later, the
gem logs a warning to the browser console when it waits in such a block.

Avoid recursion through blocks that is more than about 40 levels deep, e.g. to traverse a scene. It can
abort the Ruby VM instead of raising a `SystemStackError`. Keep the nodes to visit in an array instead.

Current versions of ruby.wasm do not release everything that Ruby passes to JavaScript, which adds up to
roughly 100 MB in ten minutes of rendering. Reload the page now and then if it runs for hours.

### Basic VR Session

```ruby
require "webxr"

# Check WebXR availability
if WebXR::System.available?
  system = WebXR::System.instance

  # Check VR support
  if system.session_supported?("immersive-vr")
    # Request VR session
    session = system.request_session("immersive-vr", required_features: ["local-floor"])

    # Get reference space
    space = session.request_reference_space("local-floor")

    # Frames only run once there is a layer to render to. gl is a WebGL context
    system.make_xr_compatible(gl)
    session.update_render_state(base_layer: WebXR::WebGLLayer.new(session, gl))

    # Animation loop, runs until the session ends
    session.each_frame do |time, frame|
      pose = frame.viewer_pose(space)
      # Render your scene using pose.views
    end
  end
end
```

### Using Helpers

```ruby
require "webxr"

# SessionManager for simplified session handling
manager = WebXR::Helpers::SessionManager.new

# Yields once the session is ready, and returns when it has ended
manager.start_vr do |session, space|
  renderer = WebXR::Helpers::RenderingHelper.new(session, gl, space)
  renderer.setup_layer

  renderer.run_frame_loop(clear_color: [0, 0, 0, 1]) do |time, frame, view, viewport|
    # Draw your scene for this view
  end
end
```

### Input Handling

```ruby
# Input events: select is the trigger or a tap on the screen, squeeze is the grip button
session.on(:select) do |event|
  source = event.input_source
  puts "Select from #{source.handedness} controller"  # "left", "right", "none"
end

# There are no events for other buttons, so compare them on each frame
input = WebXR::Helpers::InputHelper.new(session, space)

session.each_frame do |time, frame|
  input.each_button_press do |source, index|
    # 0: trigger, 1: grip, 2: touchpad, 3: thumbstick, then e.g. 4: A or X, 5: B or Y
    puts "Button #{index} of the #{source.handedness} controller pressed"
  end

  input.each_controller do |source|
    states = input.button_states(source)
    # Move by states[:thumbstick][:x] and states[:thumbstick][:y], from -1.0 to 1.0
  end
end
```

Controllers can vibrate. Without `wait: false`, `pulse` waits until the vibration ends, and the frame cannot
be used afterwards:

```ruby
source.gamepad&.haptic_actuators&.first&.pulse(0.5, 100, wait: false) # half strength for 100 ms
```

Move the user with the thumbstick by shifting the reference space:

```ruby
player = { x: 0.0, z: 0.0 }
last_time = nil

session.each_frame do |time, frame|
  seconds = (time - (last_time || time)) / 1000
  last_time = time
  gamepad = input.left_controller&.gamepad
  forward = frame.viewer_pose(space)&.transform&.forward
  next unless gamepad && forward

  # 2 m per second. Pushing the thumbstick forward yields a negative Y
  x, y = [gamepad.thumbstick_x, gamepad.thumbstick_y].map { |value| value * 2 * seconds }
  player = { x: player[:x] - (forward[:z] * x) - (forward[:x] * y), z: player[:z] + (forward[:x] * x) - (forward[:z] * y) }

  # The space moves in the opposite direction of the user
  offset = WebXR::RigidTransform.new(position: player.transform_values(&:-@))
  renderer.reference_space = input.reference_space = space.with_origin_offset(offset)
end
```

### Hand Tracking

```ruby
input = WebXR::Helpers::InputHelper.new(session, space)

session.each_frame do |time, frame|
  session.input_sources.each do |source|
    next unless source.hand

    # All 25 joints at once, or nil while the hand is not tracked
    joints = frame.hand_joints(source.hand, space)
    joints&.each { |name, joint| puts "#{name}: #{joint.position} (radius #{joint.radius})" }

    puts "Pinch!" if input.pinching?(source, frame)
  end
end
```

### AR with Hit Testing

```ruby
session = system.request_session("immersive-ar", required_features: ["hit-test"])
space = session.request_reference_space("local")
viewer_space = session.request_reference_space("viewer")

hit_test_source = session.request_hit_test_source(space: viewer_space)

# Frames only run once there is a layer to render to
system.make_xr_compatible(gl)
session.update_render_state(base_layer: WebXR::WebGLLayer.new(session, gl))

session.each_frame do |time, frame|
  frame.hit_test_results(hit_test_source).each do |result|
    pose = result.pose(space)
    # Place objects at pose.position
  end
end
```

### Anchors

An anchor stays in place in the real world while the device refines its tracking. Request the
`"anchors"` feature as well to create one from a hit test result:

```ruby
anchor = nil

session.on(:select) do |event|
  hit = event.frame.hit_test_results(hit_test_source).first
  anchor = hit.create_anchor if hit
end

session.each_frame do |time, frame|
  pose = anchor && frame.pose(anchor.anchor_space, space)
  # Draw the object at pose.position
end
```

On browsers that support it, `uuid = anchor.request_persistent_handle` keeps the anchor for later
sessions, which get it back with `session.restore_persistent_anchor(uuid)`.

### Marker Tracking

```ruby
session = system.request_session("immersive-ar", required_features: ["marker-tracking"])
space = session.request_reference_space("local")
session.resume_marker_tracking

# Frames only run once there is a layer to render to
system.make_xr_compatible(gl)
session.update_render_state(base_layer: WebXR::WebGLLayer.new(session, gl))

session.each_frame do |time, frame|
  frame.marker_tracking_results.each do |result|
    marker = result.marker
    pose = frame.pose(marker.marker_space, space)
    puts "#{marker.payload_string} at #{pose.position}" if pose
  end
end
```

### Composition Layers

The browser draws layers directly, so text and images on them stay sharper than in the scene.
Layers replace the `base_layer` that `RenderingHelper` sets up:

```ruby
session = system.request_session("immersive-vr", required_features: ["layers"])
space = session.request_reference_space("local")

binding = WebXR::WebGLBinding.new(session, gl)
scene = binding.create_projection_layer
# A panel of 1 x 0.5 m, 1 m in front of the user
panel = binding.create_quad_layer(
  space: space, transform: WebXR::RigidTransform.new(position: { z: -1 }),
  width: 1.0, height: 0.5, view_pixel_width: 1024, view_pixel_height: 512
)
session.update_render_state(layers: [scene, panel])

framebuffer = gl.createFramebuffer
render_to = lambda do |image|
  gl.bindFramebuffer(gl[:FRAMEBUFFER], framebuffer)
  gl.framebufferTexture2D(gl[:FRAMEBUFFER], gl[:COLOR_ATTACHMENT0], gl[:TEXTURE_2D], image.color_texture, 0)
  gl.viewport(*image.viewport.to_a)
end

session.each_frame do |time, frame|
  render_to.call(binding.sub_image(panel, frame))
  # Draw the panel

  frame.viewer_pose(space)&.views&.each do |view|
    render_to.call(binding.view_sub_image(scene, view))
    # Draw your scene for this view
  end
end
```

### Transforms

```ruby
offset = WebXR::RigidTransform.new(position: { z: -1 })

in_front = pose.transform * offset             # 1 m in front of the pose
in_front.position                              # => { x: ..., y: ..., z: ..., w: 1.0 }
pose.transform.transform_point(x: 0, y: 0, z: -1)
pose.transform.forward                         # unit vector the pose is facing
```

### Errors

Errors thrown by the browser are raised as `WebXR::NotSupportedError`, `WebXR::NotAllowedError`,
`WebXR::SecurityError`, `WebXR::InvalidStateError`, or their superclass `WebXR::Error`. An exception
that escapes a block called by the browser is logged to the browser console.

### Performance

Every property read crosses the Ruby/JavaScript boundary, so avoid it in the render loop where you can:

- Pass matrices to WebGL without copying them to Ruby:
  `gl.uniformMatrix4fv(location, false, view.js_projection_matrix)`, and likewise `view.js_view_matrix`
  and `transform.js_matrix`.
- Write `gl.call(:drawArrays, ...)` rather than `gl.drawArrays(...)` for calls that run many times per
  frame. The latter checks whether the method exists each time, which takes more than twice as long.
- Keep hold of poses, views and transforms within a frame. They cache their matrices, but
  `frame.viewer_pose` returns a new object each time.
- Use `frame.hand_joints` instead of calling `frame.joint_pose` for each joint, and `frame.body_joints`
  instead of calling `frame.pose` for each joint of a body.

If your code does not need the standard library of Ruby, the page loads faster without it. This halves the
download from 8 MB to 4 MB, and requires Ruby 4.0:

```html
<script type="module">
  import { DefaultRubyVM } from "https://cdn.jsdelivr.net/npm/@ruby/wasm-wasi@2.10.1/dist/browser/+esm";

  const [module, webxr] = await Promise.all([
    WebAssembly.compileStreaming(fetch("https://cdn.jsdelivr.net/npm/@ruby/4.0-wasm-wasi@2.10.1/dist/ruby.wasm")),
    fetch("https://cdn.jsdelivr.net/gh/ydah/webxr-ruby@v0.2.0/dist/webxr.rb").then((response) => response.text())
  ]);
  const { vm } = await DefaultRubyVM(module);
  vm.eval(webxr);
  await vm.evalAsync(document.getElementById("app").textContent);
</script>
<script type="text/plain" id="app">
  # Your Ruby code
</script>
```

## Development

```bash
# Install dependencies
bundle install

# Run tests with a mock of the js gem
bundle exec rake spec

# Run tests and benchmarks in the real ruby.wasm runtime (requires Node.js)
cd spec/wasm && npm ci && npm test && npm run bench

# Regenerate dist/webxr.rb after changing lib
bundle exec rake bundle

# Try the examples at http://localhost:8000/examples/run_ruby.html (requires the webrick gem)
ruby examples/server.rb
# To open them at the same address on an Android headset or phone connected by USB
adb reverse tcp:8000 tcp:8000

# Generate documentation
bundle exec rake doc
```

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/ydah/webxr-ruby.

## License

The gem is available as open source under the terms of the [MIT License](LICENSE.txt).

## Resources

- [WebXR Device API Specification](https://www.w3.org/TR/webxr/)
- [MDN WebXR Documentation](https://developer.mozilla.org/en-US/docs/Web/API/WebXR_Device_API)
- [ruby.wasm](https://github.com/ruby/ruby.wasm)
- [Immersive Web Emulator](https://chromewebstore.google.com/detail/immersive-web-emulator/cgffilbpcibhmcfbgggfhfolhkfbhmik) - Browser extension for testing
