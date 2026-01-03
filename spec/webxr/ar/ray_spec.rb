# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::AR::Ray do
  let(:js_ray) { mock_ray }
  let(:ray) { described_class.new(js_ray) }

  describe "#origin" do
    it "returns a hash with x, y, z, w keys" do
      origin = ray.origin
      expect(origin).to have_key(:x)
      expect(origin).to have_key(:y)
      expect(origin).to have_key(:z)
      expect(origin).to have_key(:w)
    end

    it "returns default origin values" do
      origin = ray.origin
      expect(origin[:x]).to eq(0.0)
      expect(origin[:y]).to eq(0.0)
      expect(origin[:z]).to eq(0.0)
      expect(origin[:w]).to eq(1.0)
    end
  end

  describe "#direction" do
    it "returns a hash with x, y, z, w keys" do
      direction = ray.direction
      expect(direction).to have_key(:x)
      expect(direction).to have_key(:y)
      expect(direction).to have_key(:z)
      expect(direction).to have_key(:w)
    end

    it "returns default direction pointing forward (-Z)" do
      direction = ray.direction
      expect(direction[:z]).to eq(-1.0)
    end
  end

  describe "#matrix" do
    it "returns a 16-element array" do
      matrix = ray.matrix
      expect(matrix).to be_an(Array)
      expect(matrix.length).to eq(16)
    end
  end

  describe "#origin_array" do
    it "returns a 3-element array" do
      origin = ray.origin_array
      expect(origin).to be_an(Array)
      expect(origin.length).to eq(3)
    end
  end

  describe "#direction_array" do
    it "returns a 3-element array" do
      direction = ray.direction_array
      expect(direction).to be_an(Array)
      expect(direction.length).to eq(3)
    end
  end
end

module MockHelpers
  def mock_ray
    JS::Object.new({
      "origin" => JS::Object.new({ "x" => 0.0, "y" => 0.0, "z" => 0.0, "w" => 1.0 }),
      "direction" => JS::Object.new({ "x" => 0.0, "y" => 0.0, "z" => -1.0, "w" => 0.0 }),
      "matrix" => JS::Object.new({
        "length" => 16,
        "toArray" => -> { Array.new(16, 0.0).tap { |a| a[0] = a[5] = a[10] = a[15] = 1.0 } }
      })
    })
  end
end
