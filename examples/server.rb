#!/usr/bin/env ruby
# frozen_string_literal: true

require "webrick"

port = ENV.fetch("PORT", 8000).to_i
# The Ruby examples load the gem from ../lib
document_root = File.expand_path("..", __dir__)

server = WEBrick::HTTPServer.new(
  Port: port,
  DocumentRoot: document_root,
  Logger: WEBrick::Log.new($stdout, WEBrick::Log::INFO),
  AccessLog: [[File.open(File::NULL, "w"), WEBrick::AccessLog::COMMON_LOG_FORMAT]]
)

puts "\n"
puts "=" * 50
puts "  WebXR Ruby Examples Server"
puts "=" * 50
puts "\n"
puts "  Serving files from: #{document_root}"
puts "\n"
puts "  Open in browser:"
puts "    http://localhost:#{port}/examples/run_ruby.html"
puts "\n"
puts "  Demos in plain JavaScript, to check whether the browser supports WebXR:"
puts "    http://localhost:#{port}/examples/hello_webxr.html"
puts "    http://localhost:#{port}/examples/ar_demo.html"
puts "    http://localhost:#{port}/examples/ar_object_placement.html"
puts "\n"
puts "  Press Ctrl+C to stop"
puts "=" * 50
puts "\n"

trap("INT") { server.shutdown }
trap("TERM") { server.shutdown }

server.start
