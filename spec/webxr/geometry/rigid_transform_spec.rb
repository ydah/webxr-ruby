# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::RigidTransform do
  describe "#position" do
    let(:js_transform) { JS::MockXRRigidTransform.new }
    let(:transform) { described_class.new(js_transform) }

    it "returns a hash with x, y, z, w keys" do
      position = transform.position
      expect(position).to have_key(:x)
      expect(position).to have_key(:y)
      expect(position).to have_key(:z)
      expect(position).to have_key(:w)
    end
  end

  describe "#orientation" do
    let(:js_transform) { JS::MockXRRigidTransform.new }
    let(:transform) { described_class.new(js_transform) }

    it "returns a hash with x, y, z, w keys" do
      orientation = transform.orientation
      expect(orientation).to have_key(:x)
      expect(orientation).to have_key(:y)
      expect(orientation).to have_key(:z)
      expect(orientation).to have_key(:w)
    end
  end

  describe "#matrix" do
    let(:js_transform) { JS::MockXRRigidTransform.new }
    let(:transform) { described_class.new(js_transform) }

    it "returns a 16-element array" do
      matrix = transform.matrix
      expect(matrix).to be_an(Array)
      expect(matrix.length).to eq(16)
    end
  end

  describe "#inverse" do
    let(:js_transform) { JS::MockXRRigidTransform.new }
    let(:transform) { described_class.new(js_transform) }

    it "returns a RigidTransform" do
      expect(transform.inverse).to be_a(described_class)
    end
  end
end
