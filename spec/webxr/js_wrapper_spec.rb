# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::JSWrapper do
  it "treats wrappers of the same JS object as equal" do
    js_space = mock_reference_space
    space = WebXR::Space.new(js_space)

    expect(space).to eq(WebXR::Space.new(js_space))
    expect(space).not_to eq(WebXR::Space.new(mock_reference_space))
    expect({ space => :found }[WebXR::Space.new(js_space)]).to eq(:found)
  end

  it "treats null and undefined as nil" do
    expect(described_class.new(JS::Object.new(nil))).to be_nil
    expect(described_class.new(JS::Object.new(:undefined))).to be_nil
    expect(described_class.new(JS::Object.new({}))).not_to be_nil
  end
end
