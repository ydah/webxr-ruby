# frozen_string_literal: true

# Draws spinning cubes with WebGL. Pull the trigger to place another one in front of the controller.
#
# This code runs only in a browser via ruby.wasm. To try it:
#
#   ruby examples/server.rb
#   open http://localhost:8000/examples/run_ruby.html?example=cubes

require "webxr"

VERTEX_SHADER = <<~GLSL
  #version 300 es
  uniform mat4 projection, view, model;
  in vec3 position;
  out vec3 color;
  void main() {
    color = position / 0.2 + 0.5;
    gl_Position = projection * view * model * vec4(position, 1.0);
  }
GLSL

FRAGMENT_SHADER = <<~GLSL
  #version 300 es
  precision mediump float;
  in vec3 color;
  out vec4 result;
  void main() { result = vec4(color, 1.0); }
GLSL

# Two triangles for each of the six sides of a cube with 0.2 m edges
CUBE = [0, 1, 2].product([-0.1, 0.1]).flat_map do |axis, side|
  [[-0.1, -0.1], [0.1, -0.1], [0.1, 0.1], [-0.1, -0.1], [0.1, 0.1], [-0.1, 0.1]].flat_map { |corner| corner.insert(axis, side) }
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
position = gl.getAttribLocation(program, "position")
gl.enableVertexAttribArray(position)
gl.vertexAttribPointer(position, 3, gl[:FLOAT], false, 0, 0)
gl.enable(gl[:DEPTH_TEST])

# Looking these up once avoids calling into JavaScript for each draw
projection, view_matrix, model = %w[projection view model].map { |name| gl.getUniformLocation(program, name) }
triangles = gl[:TRIANGLES]

WebXR::Helpers::SessionManager.new.start_vr do |session, reference_space|
  renderer = WebXR::Helpers::RenderingHelper.new(session, gl, reference_space)
  renderer.setup_layer
  input = WebXR::Helpers::InputHelper.new(session, reference_space)

  cubes = [WebXR::RigidTransform.new(position: { y: 1.5, z: -1 })]
  in_front = WebXR::RigidTransform.new(position: { z: -0.5 })
  input.on_select do |_source, _event, pose|
    cubes += [pose.transform * in_front] if pose
    puts "#{cubes.size} cubes"
  end

  spinning = []
  session.each_frame do |time, _frame|
    angle = time / 2000
    spin = WebXR::RigidTransform.new(orientation: { y: Math.sin(angle), w: Math.cos(angle) })
    spinning = cubes.map { |cube| (cube * spin).js_matrix }
  end

  renderer.run_frame_loop(clear_color: [0.1, 0.1, 0.2, 1.0]) do |_time, _frame, view, _viewport|
    gl.uniformMatrix4fv(projection, false, view.js_projection_matrix)
    gl.uniformMatrix4fv(view_matrix, false, view.js_view_matrix)
    # gl.call(:drawArrays) is faster than gl.drawArrays
    spinning.each do |matrix|
      gl.call(:uniformMatrix4fv, model, false, matrix)
      gl.call(:drawArrays, triangles, 0, 36)
    end
  end
end

puts "Session ended"
