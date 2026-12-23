# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::Depth::Information do
  let(:texture) { JS::Object.new({}) }

  it "picks the class matching the graphics API" do
    expect(described_class.wrap(mock_cpu_depth_information)).to be_a(WebXR::Depth::CPUInformation)
    expect(described_class.wrap(JS::MockLayer.webgl_depth_information)).to be_a(WebXR::Depth::WebGLInformation)
    expect(described_class.wrap(JS::Object.new({ "texture" => texture }))).to be_a(WebXR::Depth::GPUInformation)
    expect(described_class.wrap(nil)).to be_nil
  end
end
