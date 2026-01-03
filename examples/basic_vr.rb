# frozen_string_literal: true

# Basic VR Session Example
# This example demonstrates how to create a simple VR session using WebXR Ruby bindings.
#
# IMPORTANT: This code runs ONLY in a browser via ruby.wasm.
# It cannot be executed with standard Ruby (e.g., `ruby examples/basic_vr.rb`).
#
# To run this example:
# 1. Include the ruby.wasm runtime in an HTML page
# 2. Load this Ruby script using <script type="text/ruby">
# 3. Use a WebXR-compatible browser and VR headset
#
# See hello_webxr.html for a working browser example.

require "webxr"

# Check if WebXR is available
unless WebXR.available?
  puts "WebXR is not available in this browser"
  exit
end

xr = WebXR.system

# Check VR support
unless xr.session_supported?(WebXR::SessionMode::IMMERSIVE_VR)
  puts "Immersive VR is not supported"
  exit
end

# Get the WebGL canvas and context
canvas = JS.global[:document].call(:getElementById, "xr-canvas")
gl = canvas.call(:getContext, "webgl2", JS.eval("{ xrCompatible: true }"))

# Request VR session
session = xr.request_session(
  WebXR::SessionMode::IMMERSIVE_VR,
  required_features: ["local-floor"],
  optional_features: ["bounded-floor", "hand-tracking"]
)

puts "VR Session started: #{session.mode}"
puts "Enabled features: #{session.enabled_features.join(', ')}"

# Get reference space
reference_space = session.request_reference_space(WebXR::ReferenceSpaceType::LOCAL_FLOOR)

# Create WebGL layer
layer = WebXR::WebGLLayer.new(session, gl, antialias: true)
session.update_render_state(base_layer: layer)

puts "Framebuffer size: #{layer.framebuffer_width}x#{layer.framebuffer_height}"

# Setup event handlers
session.on(:end) do
  puts "VR Session ended"
end

session.on(:select) do |event|
  puts "Select event from #{event.handedness} controller"
end

session.on(:inputsourceschange) do |event|
  puts "Input sources changed"
  puts "  Added: #{event.added.length}"
  puts "  Removed: #{event.removed.length}"
end

# Rendering loop
render_frame = proc do |time, js_frame|
  session.request_animation_frame(&render_frame)

  frame = WebXR::Frame.new(js_frame)
  pose = frame.viewer_pose(reference_space)

  return unless pose

  # Bind XR framebuffer
  gl.call(:bindFramebuffer, gl[:FRAMEBUFFER], layer.framebuffer)
  gl.call(:clearColor, 0.1, 0.1, 0.2, 1.0)
  gl.call(:clear, gl[:COLOR_BUFFER_BIT] | gl[:DEPTH_BUFFER_BIT])

  # Render each view (left and right eye)
  pose.each_view do |view|
    viewport = layer.viewport(view)
    gl.call(:viewport, viewport.x, viewport.y, viewport.width, viewport.height)

    projection_matrix = view.projection_matrix
    view_matrix = view.view_matrix

    # Your 3D rendering code here
    # Use projection_matrix and view_matrix for rendering
  end

  # Process input sources
  session.input_sources.each do |source|
    next unless source.gamepad

    # Check trigger state
    if source.gamepad.trigger&.pressed?
      puts "#{source.handedness} trigger pressed"
    end
  end
end

# Start the render loop
session.request_animation_frame(&render_frame)

puts "VR rendering started"
