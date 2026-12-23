# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::VisibilityMaskChangeEvent do
  let(:event) do
    described_class.new(JS::Object.new({
      "type" => "visibilitymaskchange",
      "session" => mock_session,
      "eye" => "left",
      "index" => 0,
      "vertices" => JS::Object.new([0.0, 1.0, 0.5, 0.25]),
      "indices" => JS::Object.new([0])
    }))
  end

  it "exposes official visibility mask event attributes" do
    expect(event.eye).to eq("left")
    expect(event.index).to eq(0)
    expect(event.vertices).to eq([{ x: 0.0, y: 1.0, z: -1.0, w: 1.0 }, { x: 0.5, y: 0.25, z: -1.0, w: 1.0 }])
    expect(event.indices).to eq([0])
  end
end
