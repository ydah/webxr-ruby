# frozen_string_literal: true

# Hand Tracking Example
# This example demonstrates how to use hand tracking in WebXR Ruby.
#
# IMPORTANT: This code runs ONLY in a browser via ruby.wasm.
# It cannot be executed with standard Ruby (e.g., `ruby examples/hand_tracking.rb`).
#
# Prerequisites:
# - A WebXR-compatible browser with hand tracking support
# - A device with hand tracking capabilities (e.g., Meta Quest)
# - ruby.wasm runtime loaded in the browser

require "webxr"

# Check WebXR availability
unless WebXR.available?
  puts "WebXR is not available"
  exit
end

xr = WebXR.system

# Check hand tracking support
unless xr.session_supported?(WebXR::SessionMode::IMMERSIVE_VR)
  puts "VR is not supported"
  exit
end

# Get WebGL context
canvas = JS.global[:document].call(:getElementById, "xr-canvas")
gl = canvas.call(:getContext, "webgl2", JS.eval("{ xrCompatible: true }"))

# Request VR session with hand tracking
session = xr.request_session(
  WebXR::SessionMode::IMMERSIVE_VR,
  required_features: ["local-floor"],
  optional_features: ["hand-tracking"]
)

puts "VR Session started with hand tracking"
puts "Enabled features: #{session.enabled_features.join(', ')}"

# Get reference space
reference_space = session.request_reference_space(WebXR::ReferenceSpaceType::LOCAL_FLOOR)

# Create WebGL layer
layer = WebXR::WebGLLayer.new(session, gl)
session.update_render_state(base_layer: layer)

# Rendering loop
render_frame = proc do |time, js_frame|
  session.request_animation_frame(&render_frame)

  frame = WebXR::Frame.new(js_frame)
  pose = frame.viewer_pose(reference_space)

  next unless pose

  # Bind framebuffer
  gl.call(:bindFramebuffer, gl[:FRAMEBUFFER], layer.framebuffer)
  gl.call(:clearColor, 0.1, 0.1, 0.2, 1.0)
  gl.call(:clear, gl[:COLOR_BUFFER_BIT] | gl[:DEPTH_BUFFER_BIT])

  # Process input sources for hand tracking
  session.input_sources.each do |source|
    hand = source.hand
    next unless hand

    puts "Processing #{source.handedness} hand with #{hand.size} joints"

    # Get joint poses
    hand.each do |joint_name, joint_space|
      joint_pose = frame.joint_pose(joint_space, reference_space)
      next unless joint_pose

      position = joint_pose.transform.position
      radius = joint_pose.radius

      # Draw a sphere at each joint position
      # In a real app, you would use WebGL to render spheres
      if joint_space.tip?
        puts "  #{joint_name}: pos=(#{position[:x].round(3)}, #{position[:y].round(3)}, #{position[:z].round(3)}), radius=#{radius.round(4)}"
      end
    end

    # Detect pinch gesture (thumb tip close to index finger tip)
    thumb_tip = hand.thumb_tip
    index_tip = hand.index_finger_tip

    if thumb_tip && index_tip
      thumb_pose = frame.joint_pose(thumb_tip, reference_space)
      index_pose = frame.joint_pose(index_tip, reference_space)

      if thumb_pose && index_pose
        thumb_pos = thumb_pose.transform.position
        index_pos = index_pose.transform.position

        # Calculate distance between thumb and index tips
        dx = thumb_pos[:x] - index_pos[:x]
        dy = thumb_pos[:y] - index_pos[:y]
        dz = thumb_pos[:z] - index_pos[:z]
        distance = Math.sqrt(dx * dx + dy * dy + dz * dz)

        # Pinch detected if distance is less than 2cm
        if distance < 0.02
          puts "  PINCH detected on #{source.handedness} hand! Distance: #{(distance * 100).round(1)}cm"
        end
      end
    end
  end

  # Render views
  pose.each_view do |view|
    viewport = layer.viewport(view)
    gl.call(:viewport, viewport.x, viewport.y, viewport.width, viewport.height)
    # Your 3D rendering code here
  end
end

# Start render loop
session.request_animation_frame(&render_frame)

puts "Hand tracking demo started"
