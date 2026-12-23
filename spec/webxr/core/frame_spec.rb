# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::Frame do
  let(:frame) { described_class.new(mock_frame) }
  let(:space) { WebXR::ReferenceSpace.new(mock_reference_space("local")) }
  let(:view) { WebXR::View.new(mock_view("left")) }

  describe "#fill_poses" do
    it "supports the current WebXR signature" do
      result = frame.fill_poses([space], space, JS::Object.new({}))
      expect(result).to be true
    end
  end

  describe "#fill_joint_radii" do
    it "fills joint radii" do
      joint = WebXR::Hand::JointSpace.new(JS::Object.new({ "jointName" => "wrist" }))
      expect(frame.fill_joint_radii([joint], JS::Object.new({}))).to be true
    end
  end

  describe "#get_hit_test_results" do
    it "aliases hit_test_results" do
      source = WebXR::AR::HitTestSource.new(mock_hit_test_source)
      expect(frame.get_hit_test_results(source)).to eq([])
    end
  end

  describe "#light_estimate" do
    it "wraps light estimates" do
      estimate = frame.light_estimate(WebXR::Lighting::Probe.new(mock_light_probe))
      expect(estimate).to be_a(WebXR::Lighting::Estimate)
      expect(estimate.spherical_harmonics_coefficients).to eq([0.25, 0.5])
    end
  end

  describe "#depth_information" do
    it "wraps CPU depth information" do
      depth = frame.depth_information(view)
      expect(depth).to be_a(WebXR::Depth::CPUInformation)
      expect(depth.depth_in_meters(0.5, 0.5)).to eq(1.25)
    end
  end

  describe "#image_tracking_results" do
    it "wraps image tracking results" do
      result = frame.image_tracking_results.first
      expect(result).to be_a(WebXR::ImageTracking::Result)
      expect(result.tracking_state).to eq("tracked")
      expect(result.measured_width_in_meters).to eq(0.25)
    end
  end

  describe "#detected_planes" do
    it "wraps detected planes" do
      plane = frame.detected_planes.first
      expect(plane).to be_a(WebXR::PlaneDetection::Plane)
      expect(plane.orientation).to eq("horizontal")
      expect(plane.semantic_label).to eq("floor")
    end
  end

  describe "#detected_meshes" do
    it "wraps detected meshes" do
      mesh = frame.detected_meshes.first
      expect(mesh).to be_a(WebXR::RealWorld::Mesh)
      expect(mesh.vertices).to eq([0.0, 1.0, 2.0])
      expect(mesh.indices).to eq([0, 1, 2])
    end
  end

  describe "#body" do
    it "wraps body tracking data" do
      body = frame.body
      expect(body).to be_a(WebXR::Body::Body)
      expect(body[0].joint_name).to eq(WebXR::BodyJoint::HIPS)
      expect(body[WebXR::BodyJoint::HIPS]).to be_a(WebXR::Body::BodySpace)
    end
  end

  describe "#expressions" do
    it "wraps expression tracking values" do
      expressions = frame.expressions
      expect(expressions).to be_a(WebXR::ExpressionTracking::Expressions)
      expect(expressions[WebXR::Expression::JAW_DROP]).to eq(0.75)
    end
  end
end
