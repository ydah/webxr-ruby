# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::Hand::Hand do
  let(:js_hand) { mock_hand }
  let(:hand) { described_class.new(js_hand) }

  describe "#size" do
    it "returns 25 joints" do
      expect(hand.size).to eq(25)
    end
  end

  describe "#[]" do
    context "with string key" do
      it "returns a JointSpace for valid joint name" do
        joint = hand["wrist"]
        expect(joint).to be_a(WebXR::Hand::JointSpace)
      end
    end

    context "with integer key" do
      it "returns a JointSpace for valid index" do
        joint = hand[0] # wrist
        expect(joint).to be_a(WebXR::Hand::JointSpace)
      end

      it "returns nil for invalid index" do
        joint = hand[100]
        expect(joint).to be_nil
      end
    end
  end

  describe "#wrist" do
    it "returns the wrist joint" do
      expect(hand.wrist).to be_a(WebXR::Hand::JointSpace)
    end
  end

  describe "#finger_tips" do
    it "returns an array of finger tip joints" do
      tips = hand.finger_tips
      expect(tips).to be_an(Array)
      expect(tips.length).to eq(5)
    end
  end

  describe "#thumb" do
    it "returns an array of thumb joints" do
      thumb = hand.thumb
      expect(thumb).to be_an(Array)
      expect(thumb.length).to eq(4)
    end
  end

  describe "#each" do
    it "iterates over all joints" do
      count = 0
      hand.each { |_name, _joint| count += 1 }
      expect(count).to eq(25)
    end
  end
end
