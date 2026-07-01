# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::InputSource do
  let(:js_input_source) { mock_input_source(handedness: "right", mode: "tracked-pointer") }
  let(:input_source) { described_class.new(js_input_source) }

  describe "#handedness" do
    it "returns the handedness" do
      expect(input_source.handedness).to eq("right")
    end
  end

  describe "#target_ray_mode" do
    it "returns the target ray mode" do
      expect(input_source.target_ray_mode).to eq("tracked-pointer")
    end
  end

  describe "#right?" do
    it "returns true for right controller" do
      expect(input_source.right?).to be true
    end
  end

  describe "#left?" do
    it "returns false for right controller" do
      expect(input_source.left?).to be false
    end
  end

  describe "#tracked_pointer?" do
    it "returns true for tracked-pointer mode" do
      expect(input_source.tracked_pointer?).to be true
    end
  end

  describe "#skip_rendering?" do
    it "returns the skip rendering flag" do
      expect(input_source.skip_rendering?).to be false
    end
  end

  describe "#gamepad" do
    it "returns a Gamepad object" do
      expect(input_source.gamepad).to be_a(WebXR::Gamepad)
    end
  end

  describe "#profiles" do
    it "returns an array of profile strings" do
      profiles = input_source.profiles
      expect(profiles).to be_an(Array)
      expect(profiles.first).to eq("oculus-touch-v3")
    end
  end
end
