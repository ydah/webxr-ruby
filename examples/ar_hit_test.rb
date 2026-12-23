# frozen_string_literal: true

# AR hit testing and anchors
#
# This code runs only in a browser via ruby.wasm. To try it:
#
#   ruby examples/server.rb
#   open http://localhost:8000/examples/run_ruby.html?example=ar_hit_test

require "webxr"

canvas = JS.global[:document].getElementById("xr-canvas")
gl = canvas.getContext("webgl2", { xrCompatible: true })

manager = WebXR::Helpers::SessionManager.new

manager.start_ar(required_features: ["hit-test"], optional_features: ["anchors"]) do |session, reference_space|
  puts "Environment blend mode: #{session.environment_blend_mode}"

  # Cast rays from the center of the screen
  viewer_space = session.request_reference_space(WebXR::ReferenceSpaceType::VIEWER)
  hit_test_source = session.request_hit_test_source(space: viewer_space)

  renderer = WebXR::Helpers::RenderingHelper.new(session, gl, reference_space)
  renderer.setup_layer(alpha: true)

  place_anchor = false
  session.on(:select) { place_anchor = true }

  session.each_frame do |_time, frame|
    hit = frame.hit_test_results(hit_test_source).first

    if hit && place_anchor
      place_anchor = false
      position = hit.pose(reference_space).position.slice(:x, :y, :z)
      # Waits for a promise, so the frame must not be used afterwards
      hit.create_anchor
      puts "Placed an anchor at #{position.transform_values { |value| value.round(2) }}"
    end
  end

  renderer.run_frame_loop(clear_color: [0.0, 0.0, 0.0, 0.0]) do |_time, frame, _view, _viewport|
    frame.tracked_anchors.each do |anchor|
      pose = frame.pose(anchor.anchor_space, reference_space)
      next unless pose

      # Draw an object at pose.matrix here
    end
  end
end

puts "Session ended"
