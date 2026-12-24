# frozen_string_literal: true

require "spec_helper"

RSpec.describe "WebXR::VERSION" do
  %w[README.md docs/index.html docs/reference/index.html].each do |file|
    it "is the version that the script tags in #{file} load" do
      urls = File.read(File.expand_path("../../#{file}", __dir__)).scan(%r{webxr-ruby@([^/]+)/dist})

      expect(urls.flatten.uniq).to eq(["v#{WebXR::VERSION}"])
    end
  end
end
