# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::GPUBinding do
  let(:session) { WebXR::Session.new(mock_session("immersive-vr")) }
  let(:device) { JS::Object.new({}) }
  let(:binding) { described_class.new(session, device) }

  it "creates WebGPU-backed layers" do
    layer = binding.create_projection_layer(color_format: "bgra8unorm")
    expect(layer).to be_a(WebXR::ProjectionLayer)
  end

  it "returns GPU sub images" do
    layer = binding.create_projection_layer(color_format: "bgra8unorm")
    sub_image = binding.view_sub_image(layer, WebXR::View.new(mock_view("left")))

    expect(sub_image).to be_a(WebXR::GPUSubImage)
    expect(sub_image.color_texture).to be_a(JS::Object)
    expect(sub_image.view_descriptor).to be_a(JS::Object)
  end

  it "returns the preferred color format" do
    expect(binding.preferred_color_format).to eq("bgra8unorm")
  end
end
