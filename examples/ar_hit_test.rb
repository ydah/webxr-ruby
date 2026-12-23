# frozen_string_literal: true

# Shows a marker on the real surface you look at. Tap the screen or pull the trigger to place a cube there.
#
# This code runs only in a browser via ruby.wasm. To try it:
#
#   ruby examples/server.rb
#   open http://localhost:8000/examples/run_ruby.html?example=ar_hit_test

require "webxr"

VERTEX_SHADER = <<~GLSL
  #version 300 es
  uniform mat4 projection, view, model;
  uniform float height;
  in vec3 position;
  out vec3 color;
  void main() {
    color = position + vec3(0.5, 0.0, 0.5);
    gl_Position = projection * view * model * vec4(position * vec3(0.1, height, 0.1), 1.0);
  }
GLSL

FRAGMENT_SHADER = <<~GLSL
  #version 300 es
  precision mediump float;
  in vec3 color;
  out vec4 result;
  void main() { result = vec4(color, 1.0); }
GLSL

# Two triangles for each of the six sides of a cube that stands on the surface
CUBE = [0, 1, 2].product([0, 1]).flat_map do |axis, side|
  [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]].flat_map do |corner|
    x, y, z = corner.insert(axis, side)
    [x - 0.5, y, z - 0.5]
  end
end.freeze

canvas = JS.global[:document].getElementById("xr-canvas")
gl = canvas.getContext("webgl2", { xrCompatible: true })

program = gl.createProgram
{ VERTEX_SHADER: VERTEX_SHADER, FRAGMENT_SHADER: FRAGMENT_SHADER }.each do |type, source|
  shader = gl.createShader(gl[type])
  gl.shaderSource(shader, source)
  gl.compileShader(shader)
  gl.attachShader(program, shader)
end
gl.linkProgram(program)
raise gl.getProgramInfoLog(program).to_s unless gl.getProgramParameter(program, gl[:LINK_STATUS]) == true

gl.useProgram(program)
gl.bindBuffer(gl[:ARRAY_BUFFER], gl.createBuffer)
gl.bufferData(gl[:ARRAY_BUFFER], JS.global[:Float32Array].new(CUBE.to_js), gl[:STATIC_DRAW])
attribute = gl.getAttribLocation(program, "position")
gl.enableVertexAttribArray(attribute)
gl.vertexAttribPointer(attribute, 3, gl[:FLOAT], false, 0, 0)
gl.enable(gl[:DEPTH_TEST])

projection, view_matrix, model, height = %w[projection view model height].map { |name| gl.getUniformLocation(program, name) }
triangles = gl[:TRIANGLES]

WebXR::Helpers::SessionManager.new.start_ar(required_features: %w[hit-test anchors]) do |session, reference_space|
  puts "Environment blend mode: #{session.environment_blend_mode}"

  # Cast rays from the center of the screen
  viewer_space = session.request_reference_space(WebXR::ReferenceSpaceType::VIEWER)
  hit_test_source = session.request_hit_test_source(space: viewer_space)

  renderer = WebXR::Helpers::RenderingHelper.new(session, gl, reference_space)
  renderer.setup_layer(alpha: true)

  place_cube = false
  session.on(:select) { place_cube = true }

  marker = nil
  cubes = []
  session.each_frame do |_time, frame|
    hit = frame.hit_test_results(hit_test_source).first
    marker = hit&.pose(reference_space)&.transform
    # Anchors move as the device learns more about its surroundings
    cubes = frame.tracked_anchors.filter_map { |anchor| frame.pose(anchor.anchor_space, reference_space)&.transform }

    if marker && place_cube
      place_cube = false
      position = marker.position.slice(:x, :y, :z)
      # Waits for a promise, so the frame must not be used afterwards
      hit.create_anchor
      puts "Placed a cube at #{position.transform_values { |value| value.round(2) }}"
    end
  end

  renderer.run_frame_loop(clear_color: [0.0, 0.0, 0.0, 0.0]) do |_time, _frame, view, _viewport|
    gl.uniformMatrix4fv(projection, false, view.js_projection_matrix)
    gl.uniformMatrix4fv(view_matrix, false, view.js_view_matrix)
    draw = lambda do |transform, meters|
      gl.call(:uniformMatrix4fv, model, false, transform.js_matrix)
      gl.call(:uniform1f, height, meters)
      gl.call(:drawArrays, triangles, 0, 36)
    end
    draw.call(marker, 0.005) if marker
    cubes.each { |cube| draw.call(cube, 0.1) }
  end
end

puts "Session ended"
