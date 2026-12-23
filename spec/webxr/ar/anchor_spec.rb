# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::AR::Anchor do
  let(:js_anchor) { mock_anchor }
  let(:anchor) { described_class.new(js_anchor) }

  describe "#anchor_space" do
    it "returns a Space object" do
      expect(anchor.anchor_space).to be_a(WebXR::Space)
    end
  end

  describe "#deleted?" do
    it "returns false initially" do
      expect(anchor.deleted?).to be false
    end

    it "returns true after delete is called" do
      anchor.delete
      expect(anchor.deleted?).to be true
    end
  end

  describe "#request_persistent_handle" do
    it "returns a persistent handle" do
      expect(anchor.request_persistent_handle).to eq("anchor-1")
    end
  end

  describe "#delete" do
    it "marks the anchor as deleted" do
      expect { anchor.delete }.to change { anchor.deleted? }.from(false).to(true)
    end
  end
end

RSpec.describe WebXR::AR::AnchorSet do
  let(:js_anchor_set) { mock_set([mock_anchor, mock_anchor]) }
  let(:anchor_set) { described_class.new(js_anchor_set) }

  describe "#size" do
    it "returns the number of anchors" do
      expect(anchor_set.size).to eq(2)
    end
  end

  describe "#empty?" do
    it "returns false when anchors exist" do
      expect(anchor_set.empty?).to be false
    end

    it "returns true for empty set" do
      empty_set = described_class.new(mock_set([]))
      expect(empty_set.empty?).to be true
    end
  end

  describe "#each" do
    it "wraps every anchor and lets the block break out" do
      expect(anchor_set.to_a).to all(be_a(WebXR::AR::Anchor))
      expect(anchor_set.first).to be_a(WebXR::AR::Anchor)
    end
  end
end
