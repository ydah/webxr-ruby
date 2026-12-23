# frozen_string_literal: true

# Hand tracking with pinch detection
#
# This code runs only in a browser via ruby.wasm. To try it:
#
#   ruby examples/server.rb
#   open http://localhost:8000/examples/run_ruby.html?example=hand_tracking

require "webxr"

canvas = JS.global[:document].getElementById("xr-canvas")
gl = canvas.getContext("webgl2", { xrCompatible: true })

manager = WebXR::Helpers::SessionManager.new

manager.start_vr(optional_features: ["hand-tracking"]) do |session, reference_space|
  puts "Enabled features: #{session.enabled_features.join(', ')}"

  renderer = WebXR::Helpers::RenderingHelper.new(session, gl, reference_space)
  renderer.setup_layer
  input = WebXR::Helpers::InputHelper.new(session, reference_space)
  pinching = {}

  session.each_frame do |_time, frame|
    session.input_sources.each do |source|
      hand = source.hand
      # Fetches all 25 joints at once
      joints = hand && frame.hand_joints(hand, reference_space)
      next unless joints

      joints.each_value do |joint|
        # Draw a sphere of joint.radius at joint.position here
      end

      pinch = input.pinching?(source, frame)
      puts "#{source.handedness} hand #{pinch ? 'pinched' : 'released'}" if pinch != pinching.fetch(source.handedness, false)
      pinching[source.handedness] = pinch
    end
  end

  renderer.run_frame_loop(clear_color: [0.1, 0.1, 0.2, 1.0]) do |_time, _frame, _view, _viewport|
    # Draw the scene here
  end
end

puts "Session ended"
