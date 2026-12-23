# frozen_string_literal: true

# Controller input using the helpers
#
# This code runs only in a browser via ruby.wasm. To try it:
#
#   ruby examples/server.rb
#   open http://localhost:8000/examples/run_ruby.html?example=controller_input

require "webxr"

canvas = JS.global[:document].getElementById("xr-canvas")
gl = canvas.getContext("webgl2", { xrCompatible: true })

manager = WebXR::Helpers::SessionManager.new

# start_vr returns when the session has ended
manager.start_vr(optional_features: ["hand-tracking"]) do |session, reference_space|
  puts "VR session started"

  renderer = WebXR::Helpers::RenderingHelper.new(session, gl, reference_space)
  renderer.setup_layer(antialias: true, framebuffer_scale_factor: 1.0)

  input = WebXR::Helpers::InputHelper.new(session, reference_space)
  input.on_select do |source, _event, pose|
    position = pose&.position&.slice(:x, :y, :z)&.transform_values { |value| value.round(2) }
    puts "Select from #{source.handedness} controller at #{position}"
  end
  input.on_squeeze { |source, _event, _pose| puts "Squeeze from #{source.handedness} controller" }

  # Read input once per frame. The render loop below runs once per view.
  thumbsticks = {}
  session.each_frame do |_time, _frame|
    input.each_button_press { |source, index| puts "Button #{index} of the #{source.handedness} controller pressed" }

    input.each_controller do |controller|
      thumbstick = input.button_states(controller)[:thumbstick]
      next unless thumbstick

      hand = controller.handedness
      position = thumbstick.values_at(:x, :y).map { |value| value.round(1) }
      puts "#{hand} thumbstick: #{position}" if position != thumbsticks.fetch(hand, [0.0, 0.0])
      thumbsticks[hand] = position
    end
  end

  renderer.run_frame_loop(clear_color: [0.0, 0.0, 0.2, 1.0]) do |_time, _frame, _view, _viewport|
    # Draw the scene here
  end
end

puts "Session ended"
