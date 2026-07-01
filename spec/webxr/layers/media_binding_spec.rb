# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::MediaBinding do
  let(:session) { WebXR::Session.new(mock_session("immersive-vr")) }
  let(:binding) { described_class.new(session) }
  let(:media) { JS::Object.new({}) }

  describe "#create_quad_layer" do
    it "returns a media-backed quad layer" do
      expect(binding.create_quad_layer(media)).to be_a(WebXR::QuadLayer)
    end
  end

  describe "#create_cylinder_layer" do
    it "returns a media-backed cylinder layer" do
      expect(binding.create_cylinder_layer(media)).to be_a(WebXR::CylinderLayer)
    end
  end

  describe "#create_equirect_layer" do
    it "returns a media-backed equirect layer" do
      expect(binding.create_equirect_layer(media)).to be_a(WebXR::EquirectLayer)
    end
  end
end
