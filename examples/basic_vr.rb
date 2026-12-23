# frozen_string_literal: true

# Basic VR session using the low-level API
#
# This code runs only in a browser via ruby.wasm. To try it:
#
#   ruby examples/server.rb
#   open http://localhost:8000/examples/run_ruby.html?example=basic_vr

require "webxr"

raise WebXR::NotSupportedError, "WebXR needs a supporting browser, and HTTPS or localhost" unless WebXR.available?

xr = WebXR.system
unless xr.session_supported?(WebXR::SessionMode::IMMERSIVE_VR)
  raise WebXR::NotSupportedError, "Immersive VR is not supported"
end

canvas = JS.global[:document].getElementById("xr-canvas")
gl = canvas.getContext("webgl2", { xrCompatible: true })

session = xr.request_session(
  WebXR::SessionMode::IMMERSIVE_VR,
  required_features: ["local-floor"],
  optional_features: ["bounded-floor", "hand-tracking"]
)
puts "VR session started: #{session.mode}"
puts "Enabled features: #{session.enabled_features.join(', ')}"

reference_space = session.request_reference_space(WebXR::ReferenceSpaceType::LOCAL_FLOOR)
layer = WebXR::WebGLLayer.new(session, gl, antialias: true)
session.update_render_state(base_layer: layer)
puts "Framebuffer size: #{layer.framebuffer_width}x#{layer.framebuffer_height}"

session.on(:end) { puts "VR session ended" }
session.on(:select) { |event| puts "Select from #{event.handedness} controller" }
session.on(:inputsourceschange) do |event|
  puts "Input sources: #{event.added.length} added, #{event.removed.length} removed"
end

clear_mask = gl[:COLOR_BUFFER_BIT].to_i | gl[:DEPTH_BUFFER_BIT].to_i

session.each_frame do |_time, frame|
  pose = frame.viewer_pose(reference_space)
  next unless pose

  gl.bindFramebuffer(gl[:FRAMEBUFFER], layer.framebuffer)
  gl.clearColor(0.1, 0.1, 0.2, 1.0)
  gl.clear(clear_mask)

  pose.each_view do |view|
    gl.viewport(*layer.viewport(view).to_a)

    # Draw the scene here. The js_ variants pass matrices to WebGL without copying them to Ruby:
    #   gl.uniformMatrix4fv(projection_location, false, view.js_projection_matrix)
    #   gl.uniformMatrix4fv(view_location, false, view.js_view_matrix)
  end
end

puts "Rendering started"
