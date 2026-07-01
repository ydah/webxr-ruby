# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::WebGLBinding do
  let(:session) { WebXR::Session.new(mock_session("immersive-vr")) }
  let(:context) { JS::Object.new({}) }
  let(:binding) { described_class.new(session, context) }

  describe "#create_projection_layer" do
    it "returns a projection layer" do
      layer = binding.create_projection_layer(texture_type: WebXR::TextureType::TEXTURE_ARRAY)
      expect(layer).to be_a(WebXR::ProjectionLayer)
      expect(layer.texture_size).to eq(width: 1024, height: 1024)
      expect(layer.delta_pose).to be_a(WebXR::RigidTransform)
    end
  end

  describe "#uses_depth_values?" do
    it "returns the compositor depth usage flag" do
      expect(binding.uses_depth_values?).to be false
    end
  end

  describe "#create_quad_layer" do
    it "returns a quad layer" do
      layer = binding.create_quad_layer(width: 1.0, height: 0.5)
      expect(layer).to be_a(WebXR::QuadLayer)
      expect(layer.width).to eq(1.0)
    end
  end

  describe "#create_cylinder_layer" do
    it "returns a cylinder layer" do
      layer = binding.create_cylinder_layer
      expect(layer).to be_a(WebXR::CylinderLayer)
      expect(layer.central_angle).to eq(1.57)
    end
  end

  describe "#create_equirect_layer" do
    it "returns an equirect layer" do
      layer = binding.create_equirect_layer
      expect(layer).to be_a(WebXR::EquirectLayer)
      expect(layer.radius).to eq(3.0)
    end
  end

  describe "#create_cube_layer" do
    it "returns a cube layer" do
      expect(binding.create_cube_layer).to be_a(WebXR::CubeLayer)
    end
  end

  describe "#sub_image" do
    it "returns a WebGL sub image" do
      layer = binding.create_projection_layer
      sub_image = binding.sub_image(layer, WebXR::Frame.new(mock_frame), WebXR::Eye::LEFT)
      expect(sub_image).to be_a(WebXR::WebGLSubImage)
      expect(sub_image.color_texture_width).to eq(320)
      expect(sub_image.depth_stencil_texture_width).to eq(160)
      expect(sub_image.motion_vector_texture_height).to eq(120)
    end
  end

  describe "#depth_information" do
    it "wraps WebGL depth information" do
      info = binding.depth_information(WebXR::View.new(mock_view("left")))
      expect(info).to be_a(WebXR::Depth::WebGLInformation)
      expect(info.texture_type).to eq("texture")
      expect(info.image_index).to eq(0)
    end
  end

  describe "#camera_image" do
    it "accepts an XRCamera wrapper" do
      camera = WebXR::RawCamera::Camera.new(JS::Object.new({ "width" => 1, "height" => 1 }))
      expect(binding.camera_image(camera)).to be_a(JS::Object)
    end
  end

  describe "#foveate_bound_texture" do
    it "delegates fixed foveation to the binding" do
      expect { binding.foveate_bound_texture(0x0DE1, 0.5) }.not_to raise_error
    end
  end
end
