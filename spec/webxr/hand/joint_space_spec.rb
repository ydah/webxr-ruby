# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::Hand::JointSpace do
  let(:js_joint_space) { mock_joint_space("index-finger-tip") }
  let(:joint_space) { described_class.new(js_joint_space) }

  describe "#joint_name" do
    it "returns the joint name" do
      expect(joint_space.joint_name).to eq("index-finger-tip")
    end
  end

  describe "#type" do
    it "returns 'joint-space'" do
      expect(joint_space.type).to eq("joint-space")
    end
  end

  describe "#tip?" do
    it "returns true for tip joints" do
      expect(joint_space.tip?).to be true
    end

    it "returns false for non-tip joints" do
      wrist = described_class.new(mock_joint_space("wrist"))
      expect(wrist.tip?).to be false
    end
  end

  describe "#index_finger?" do
    it "returns true for index finger joints" do
      expect(joint_space.index_finger?).to be true
    end

    it "returns false for other fingers" do
      thumb = described_class.new(mock_joint_space("thumb-tip"))
      expect(thumb.index_finger?).to be false
    end
  end

  describe "#wrist?" do
    it "returns true for wrist joint" do
      wrist = described_class.new(mock_joint_space("wrist"))
      expect(wrist.wrist?).to be true
    end

    it "returns false for other joints" do
      expect(joint_space.wrist?).to be false
    end
  end
end

module MockHelpers
  def mock_joint_space(name = "wrist")
    JS::Object.new({
      "jointName" => name
    })
  end
end
