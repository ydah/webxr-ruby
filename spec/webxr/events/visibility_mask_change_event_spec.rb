# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::VisibilityMaskChangeEvent do
  let(:event) do
    described_class.new(JS::Object.new({
      "type" => "visibilitymaskchange",
      "session" => mock_session,
      "eye" => "left",
      "index" => 0,
      "vertices" => JS::Object.new({
        "length" => 1,
        "0" => JS::Object.new({ "x" => 0.0, "y" => 1.0, "z" => 2.0, "w" => 1.0 })
      }),
      "indices" => JS::Object.new({ "length" => 1, "0" => 0 })
    }))
  end

  it "exposes official visibility mask event attributes" do
    expect(event.eye).to eq("left")
    expect(event.index).to eq(0)
    expect(event.vertices.first).to eq(x: 0.0, y: 1.0, z: 2.0, w: 1.0)
    expect(event.indices).to eq([0])
  end
end
