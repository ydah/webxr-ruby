# frozen_string_literal: true

require_relative "lib/webxr/version"

Gem::Specification.new do |spec|
  spec.name = "webxr"
  spec.version = WebXR::VERSION
  spec.authors = ["Yudai Takada"]
  spec.email = ["t.yudai92@gmail.com"]

  spec.summary = "WebXR Device API bindings for Ruby"
  spec.description = "Complete Ruby bindings for the WebXR Device API, enabling VR/AR application development in Ruby via ruby.wasm"
  spec.homepage = "https://github.com/ydah/webxr-ruby"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2.0"

  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["documentation_uri"] = "https://ydah.github.io/webxr-ruby/reference/"
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      (File.expand_path(f) == __FILE__) ||
        f.start_with?(*%w[bin/ dist/ docs/ test/ spec/ features/ .git .github .rspec appveyor Gemfile])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_dependency "js", "~> 2.0"
end
