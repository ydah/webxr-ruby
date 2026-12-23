# frozen_string_literal: true

# Compares the bulk paths with reading the same data one JS value at a time.

def measure(label, count)
  samples = Array.new(5) do
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    count.times { yield }
    (Process.clock_gettime(Process::CLOCK_MONOTONIC) - started) / count * 1_000_000
  end
  puts format("%-44s median %9.1f us  (min %.1f, max %.1f)", label, samples.sort[2], *samples.minmax)
end

def each_value(array)
  Array.new(array[:length].to_i) { |i| array[i].to_f }
end

session = WebXR.system.request_session("immersive-vr")
space = session.request_reference_space("local")

[16, 3000].each do |size|
  array = JS.eval("return Float32Array.from({ length: #{size} }, Math.random)")
  raise "mismatch" unless WebXR::Interop.numbers(array, :Float32Array) == each_value(array)

  measure("Float32Array(#{size}) one by one", 30_000 / size) { each_value(array) }
  measure("Float32Array(#{size}) in bulk", 30_000 / size) { WebXR::Interop.numbers(array, :Float32Array) }
end

done = false
session.request_animation_frame do |_time, frame|
  hand = session.input_sources.first.hand
  measure("hand: joint_pose for 25 joints", 20) do
    hand.each do |_name, joint|
      pose = frame.joint_pose(joint, space)
      [pose.matrix, pose.radius]
    end
  end
  measure("hand: hand_joints", 20) { frame.hand_joints(hand, space) }

  view = frame.viewer_pose(space).left_view
  measure("view matrix, first read", 200) { WebXR::View.new(view.js).view_matrix }
  measure("view matrix, repeated read", 200) { view.view_matrix }
  measure("view matrix, js_view_matrix", 200) { WebXR::View.new(view.js).js_view_matrix }
  done = true
end
JS.eval("return new Promise((resolve) => setTimeout(resolve, 50))").await
raise "benchmark did not run" unless done

finish
