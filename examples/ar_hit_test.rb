# frozen_string_literal: true

# AR Hit Test Example
# This example demonstrates how to use AR hit testing in WebXR Ruby.
#
# IMPORTANT: This code runs ONLY in a browser via ruby.wasm.
# It cannot be executed with standard Ruby (e.g., `ruby examples/ar_hit_test.rb`).
#
# To run this example:
# 1. Use the ar_demo.html file which loads ruby.wasm
# 2. Or embed this code in an HTML page with ruby.wasm runtime
#
# Prerequisites:
# - A WebXR-compatible browser with AR support
# - A device with AR capabilities (e.g., smartphone with ARCore/ARKit)
# - ruby.wasm runtime loaded in the browser

require "webxr"

# Check WebXR availability
unless WebXR.available?
  puts "WebXR is not available"
  exit
end

xr = WebXR.system

# Check AR support
unless xr.session_supported?(WebXR::SessionMode::IMMERSIVE_AR)
  puts "AR is not supported"
  exit
end

# Get WebGL context
canvas = JS.global[:document].call(:getElementById, "xr-canvas")
gl = canvas.call(:getContext, "webgl2", JS.eval("{ xrCompatible: true }"))

# Request AR session with hit testing
session = xr.request_session(
  WebXR::SessionMode::IMMERSIVE_AR,
  required_features: ["local", "hit-test"],
  optional_features: ["dom-overlay", "light-estimation"]
)

puts "AR Session started"
puts "Enabled features: #{session.enabled_features.join(', ')}"
puts "Environment blend mode: #{session.environment_blend_mode}"

# Get reference space
reference_space = session.request_reference_space(WebXR::ReferenceSpaceType::LOCAL)
viewer_space = session.request_reference_space(WebXR::ReferenceSpaceType::VIEWER)

# Create WebGL layer
layer = WebXR::WebGLLayer.new(session, gl, alpha: true)
session.update_render_state(base_layer: layer)

# Request hit test source
# This will test rays cast from the viewer (screen center)
hit_test_source = nil

# In a real implementation, you would use the session's requestHitTestSource method
# hit_test_promise = session.js.call(:requestHitTestSource, JS.eval("{ space: viewerSpace.js }"))
# hit_test_source = WebXR::AR::HitTestSource.new(JS.await(hit_test_promise))

# Store placed anchors
anchors = []

# Handle select events to place anchors
session.on(:select) do |event|
  frame = event.frame
  source = event.input_source

  # Get the pose where the user selected
  pose = event.pose(reference_space)
  next unless pose

  position = pose.transform.position
  puts "Select at position: (#{position[:x].round(3)}, #{position[:y].round(3)}, #{position[:z].round(3)})"

  # Create an anchor at this position
  begin
    anchor = frame.create_anchor(pose.transform, reference_space)
    anchors << anchor
    puts "Created anchor ##{anchors.length}"
  rescue => e
    puts "Failed to create anchor: #{e.message}"
  end
end

# Rendering loop
render_frame = proc do |time, js_frame|
  session.request_animation_frame(&render_frame)

  frame = WebXR::Frame.new(js_frame)
  pose = frame.viewer_pose(reference_space)

  next unless pose

  # Clear with transparent background for AR
  gl.call(:bindFramebuffer, gl[:FRAMEBUFFER], layer.framebuffer)
  gl.call(:clearColor, 0.0, 0.0, 0.0, 0.0)
  gl.call(:clear, gl[:COLOR_BUFFER_BIT] | gl[:DEPTH_BUFFER_BIT])

  # Process hit test results (if hit test source is available)
  if hit_test_source
    results = frame.hit_test_results(hit_test_source)

    if results.any?
      # Get the first (closest) hit
      hit = results.first
      hit_pose = hit.pose(reference_space)

      if hit_pose
        position = hit_pose.transform.position
        # Draw a reticle at the hit position
        # puts "Hit at: (#{position[:x].round(3)}, #{position[:y].round(3)}, #{position[:z].round(3)})"
      end
    end
  end

  # Get tracked anchors and render objects at their positions
  frame.tracked_anchors.each do |anchor|
    anchor_pose = frame.pose(anchor.anchor_space, reference_space)
    next unless anchor_pose

    position = anchor_pose.transform.position
    # Render your 3D object at this position
    # In a real app, you would draw a cube, model, etc.
  end

  # Render each view
  pose.each_view do |view|
    viewport = layer.viewport(view)
    gl.call(:viewport, viewport.x, viewport.y, viewport.width, viewport.height)

    projection = view.projection_matrix
    view_matrix = view.view_matrix

    # Your 3D rendering code here
    # Render anchored objects, reticle, etc.
  end
end

# Start render loop
session.request_animation_frame(&render_frame)

# Handle session end
session.on(:end) do
  puts "AR Session ended"
  puts "Total anchors created: #{anchors.length}"

  # Clean up anchors
  anchors.each(&:delete)
end

puts "AR hit test demo started"
puts "Tap on surfaces to place anchors"
