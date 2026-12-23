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
  <a href="https://ydah.github.io/webxr-ruby/">Website</a> · <a href="https://ydah.github.io/webxr-ruby/reference/">Reference Guide</a> · <a href="#installation">Installation</a> · <a href="#usage">Usage</a>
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

The gem runs inside the browser, so it has to be available to ruby.wasm. Either package it into a
`.wasm` file with [ruby_wasm](https://github.com/ruby/ruby.wasm#gem-extension-support), or load its
files over HTTP as [examples/run_ruby.html](examples/run_ruby.html) does.

## Requirements

- Ruby 3.2+
- [ruby.wasm](https://github.com/ruby/ruby.wasm) runtime (for browser execution)
- WebXR-compatible browser (Chrome, Edge, Firefox, etc.)

## Usage

Methods that wait for the browser, such as `session_supported?` and `request_session`, need an async
context: use `<script type="text/ruby" data-eval="async">` or `vm.evalAsync`. Blocks passed to this
gem (`on`, `each_frame`, ...) can call them too. Browsers only start immersive sessions in response to
a user action such as a click.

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
# Access controllers
session.input_sources.each do |source|
  puts "Controller: #{source.handedness}"  # "left", "right", "none"

  if source.gamepad
    source.gamepad.buttons.each_with_index do |button, i|
      puts "Button #{i} pressed" if button.pressed?
    end
  end
end

# Input events
session.on(:select) do |event|
  source = event.input_source
  puts "Select from #{source.handedness} controller"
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

session.each_frame do |time, frame|
  frame.hit_test_results(hit_test_source).each do |result|
    pose = result.pose(space)
    # Place objects at pose.position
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
- Keep hold of poses, views and transforms within a frame. They cache their matrices, but
  `frame.viewer_pose` returns a new object each time.
- Use `frame.hand_joints` instead of calling `frame.joint_pose` for each joint.

## Development

```bash
# Install dependencies
bundle install

# Run tests with a mock of the js gem
bundle exec rake spec

# Run tests and benchmarks in the real ruby.wasm runtime (requires Node.js)
cd spec/wasm && npm ci && npm test && npm run bench

# Try the examples at http://localhost:8000/examples/run_ruby.html (requires the webrick gem)
ruby examples/server.rb

# Generate documentation
bundle exec rake doc
```

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/ydah/webxr-ruby.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Resources

- [WebXR Device API Specification](https://www.w3.org/TR/webxr/)
- [MDN WebXR Documentation](https://developer.mozilla.org/en-US/docs/Web/API/WebXR_Device_API)
- [ruby.wasm](https://github.com/ruby/ruby.wasm)
- [Immersive Web Emulator](https://github.com/nickolinko/webxr-emulator-extension) - Browser extension for testing
