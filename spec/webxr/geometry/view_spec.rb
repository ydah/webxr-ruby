# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::View do
  let(:view) { described_class.new(mock_view("left")) }

  describe "#index" do
    it "returns the view index" do
      expect(view.index).to eq(0)
    end
  end

  describe "#camera" do
    it "returns a raw camera wrapper" do
      expect(view.camera).to be_a(WebXR::RawCamera::Camera)
      expect(view.camera.width).to eq(640)
    end
  end

  describe "#visibility_mask" do
    it "returns a visibility mask wrapper" do
      mask = view.visibility_mask
      expect(mask).to be_a(WebXR::VisibilityMask)
      expect(mask.indices).to eq([0])
    end
  end

  describe "#first_person_observer?" do
    it "returns the AR first-person observer flag" do
      expect(view.first_person_observer?).to be false
    end
  end
end
