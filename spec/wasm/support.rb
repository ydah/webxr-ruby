# frozen_string_literal: true

FAILURES = []

def test(name)
  yield
  puts "ok   #{name}"
rescue Exception => e
  FAILURES << name
  puts "FAIL #{name}: #{e.class}: #{e.message.lines.first&.chomp} (#{e.backtrace&.first})"
end

def assert_equal(expected, actual)
  raise "expected #{expected.inspect}, got #{actual.inspect}" unless expected == actual
end

def assert_raises(error_class)
  yield
rescue error_class => e
  e
else
  raise "expected #{error_class}"
end

def sleep_ms(duration)
  JS.eval("return new Promise((resolve) => setTimeout(resolve, #{duration}))").await
end

def wait_until
  deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 20
  until yield
    raise "timed out" if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline

    sleep_ms(1)
  end
end

def capture_console_errors
  console = JS.global[:console]
  original = console[:error]
  messages = []
  console[:error] = proc { |message| messages << message.to_s; nil }
  yield
  messages
rescue StandardError => e
  raise [e.message, *messages].join("; ")
ensure
  console[:error] = original
end

def with_frame(session)
  done = false
  result = error = nil
  session.request_animation_frame do |_time, frame|
    result = yield frame
  rescue StandardError => e
    error = e
  ensure
    done = true
  end
  wait_until { done }
  raise error if error

  result
end

def finish
  puts "#{FAILURES.size} failures"
  # Loops left running by a test would keep the process alive
  JS.global[:process].exit(FAILURES.empty? ? 0 : 1)
end
