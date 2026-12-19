<div align="center">

# WebXR Ruby

<p align="center">
  <a href="https://rubygems.org/gems/webxr"><img src="https://img.shields.io/gem/v/webxr?style=flat-square&amp;label=gem&amp;color=319e8c&amp;logo=rubygems&amp;logoColor=white" alt="RubyGems version"></a>
  <a href="https://rubygems.org/gems/webxr"><img src="https://img.shields.io/gem/dt/webxr?style=flat-square&amp;label=downloads&amp;color=4d69af" alt="Total RubyGems downloads"></a>
  <a href="webxr.gemspec"><img src="https://img.shields.io/badge/Ruby-3.2%2B-cc342d?style=flat-square&amp;logo=ruby&amp;logoColor=white" alt="Ruby &gt;= 3.2.0"></a>
  <a href="https://github.com/ydah/webxr-ruby/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/ydah/webxr-ruby/ci.yml?style=flat-square&amp;branch=main&amp;label=CI" alt="CI status"></a>
  <a href="https://rubygems.org/gems/webxr"><img src="https://img.shields.io/badge/license-MIT-356aa0?style=flat-square" alt="MIT license"></a>
</p>

<p align="center">
  <a href="https://github.com/ydah/webxr-ruby/actions/workflows/codeql.yml"><img src="https://img.shields.io/github/actions/workflow/status/ydah/webxr-ruby/codeql.yml?style=flat-square&amp;branch=main&amp;label=CodeQL" alt="CodeQL status"></a>
  <a href="https://github.com/ydah/webxr-ruby/actions/workflows/zizmor.yml"><img src="https://img.shields.io/github/actions/workflow/status/ydah/webxr-ruby/zizmor.yml?style=flat-square&amp;branch=main&amp;label=zizmor" alt="zizmor status"></a>
  <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/changelog-history-626b80?style=flat-square" alt="Changelog"></a>
  <a href="https://github.com/ydah/webxr-ruby/issues"><img src="https://img.shields.io/github/issues/ydah/webxr-ruby?style=flat-square&amp;label=issues" alt="Open issues"></a>
</p>

<p align="center">
  <a href="#installation">Installation</a> · <a href="#requirements">Requirements</a> · <a href="#usage">Usage</a> · <a href="#development">Development</a> · <a href="#contributing">Contributing</a>
</p>

</div>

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

## Requirements

- Ruby 3.2+
- [ruby.wasm](https://github.com/ruby/ruby.wasm) runtime (for browser execution)
- WebXR-compatible browser (Chrome, Edge, Firefox, etc.)

## Usage

### Basic VR Session

```ruby
require "webxr"

# Check WebXR availability
if WebXR::System.available?
  system = WebXR::System.instance

  # Check VR support
  if system.session_supported?("immersive-vr")
    # Request VR session
    session = system.request_session("immersive-vr")

    # Get reference space
    space = session.request_reference_space("local-floor")

    # Animation loop
    session.request_animation_frame do |time, frame|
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

manager.start_vr do |session, space|
  # Automatically handles setup and cleanup
  session.request_animation_frame do |time, frame|
    # Your render loop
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

### AR with Hit Testing

```ruby
session = system.request_session("immersive-ar", required_features: ["hit-test"])
space = session.request_reference_space("local")
viewer_space = session.request_reference_space("viewer")

hit_test_source = session.request_hit_test_source(space: viewer_space)

session.request_animation_frame do |time, frame|
  results = frame.get_hit_test_results(hit_test_source)

  results.each do |result|
    pose = result.get_pose(space)
    # Place objects at hit position
  end
end
```

## Development

```bash
# Install dependencies
bundle install

# Run tests
bundle exec rake spec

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
