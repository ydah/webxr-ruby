# frozen_string_literal: true

require "bundler/gem_tasks"
require "rspec/core/rake_task"

RSpec::Core::RakeTask.new(:spec)

task default: :spec

desc "Generate YARD documentation"
task :doc do
  sh "bundle exec yard doc"
end

desc "Open YARD documentation server"
task :doc_server do
  sh "bundle exec yard server --reload"
end

desc "Run all checks"
task check: :spec
