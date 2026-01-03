# frozen_string_literal: true

# Controller Input Example
# This example demonstrates how to handle VR controller input using the InputHelper.
#
# IMPORTANT: This code runs ONLY in a browser via ruby.wasm.
# It cannot be executed with standard Ruby (e.g., `ruby examples/controller_input.rb`).
#
# See hello_webxr.html for a working browser example.

require "webxr"

# Use the SessionManager for easier session handling
manager = WebXR::Helpers::SessionManager.new

unless manager.available?
  puts "WebXR is not available"
  exit
end

unless manager.supports?(WebXR::SessionMode::IMMERSIVE_VR)
  puts "VR is not supported"
  exit
end

# Get WebGL context
canvas = JS.global[:document].call(:getElementById, "xr-canvas")
gl = canvas.call(:getContext, "webgl2", JS.eval("{ xrCompatible: true }"))

# Start VR session with block for automatic cleanup
manager.start_vr(optional_features: ["hand-tracking"]) do |session, reference_space|
  puts "VR Session started"

  # Setup rendering
  renderer = WebXR::Helpers::RenderingHelper.new(session, gl, reference_space)
  renderer.setup_layer(antialias: true, framebuffer_scale_factor: 1.0)

  # Setup input handling
  input = WebXR::Helpers::InputHelper.new(session, reference_space)

  # Handle select events (trigger press)
  input.on_select do |source, event, pose|
    if pose
      position = pose.transform.position
      puts "Select at position: (#{position[:x].round(2)}, #{position[:y].round(2)}, #{position[:z].round(2)})"
    end

    case source.handedness
    when WebXR::Handedness::LEFT
      puts "Left controller select"
    when WebXR::Handedness::RIGHT
      puts "Right controller select"
    end
  end

  # Handle squeeze events (grip button)
  input.on_squeeze do |source, event, pose|
    puts "Squeeze from #{source.handedness} controller"
  end

  # Run render loop
  renderer.run_frame_loop do |time, frame, view, viewport|
    # Clear with dark blue color
    renderer.clear(r: 0.0, g: 0.0, b: 0.2, a: 1.0)

    # Get controller states
    input.each_controller do |controller|
      states = input.button_states(controller)

      # Check thumbstick movement
      thumbstick_x = states[:thumbstick][:x]
      thumbstick_y = states[:thumbstick][:y]

      if thumbstick_x.abs > 0.1 || thumbstick_y.abs > 0.1
        puts "#{controller.handedness} thumbstick: (#{thumbstick_x.round(2)}, #{thumbstick_y.round(2)})"
      end

      # Get controller pose
      pose = input.grip_pose_for(controller, frame)
      if pose
        # Use pose.transform.matrix for rendering controller model
      end
    end

    # Your 3D rendering code here
    projection = view.projection_matrix
    view_matrix = view.view_matrix
  end
end

puts "Session ended"
