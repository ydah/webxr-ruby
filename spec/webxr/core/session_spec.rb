# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::Session do
  let(:js_session) { mock_session("immersive-vr") }
  let(:session) { described_class.new(js_session) }

  describe "#mode" do
    it "returns the session mode" do
      expect(session.mode).to eq("immersive-vr")
    end
  end

  describe "#visibility_state" do
    it "returns the visibility state" do
      expect(session.visibility_state).to eq("visible")
    end
  end

  describe "#frame_rate" do
    it "returns the frame rate" do
      expect(session.frame_rate).to eq(90.0)
    end
  end

  describe "#ended?" do
    it "returns false for active session" do
      expect(session.ended?).to be false
    end
  end

  describe "#render_state" do
    it "returns a RenderState object" do
      expect(session.render_state).to be_a(WebXR::RenderState)
    end
  end

  describe "#input_sources" do
    it "returns an InputSourceArray" do
      expect(session.input_sources).to be_a(WebXR::InputSourceArray)
    end
  end

  describe "#request_reference_space" do
    it "returns a ReferenceSpace for local-floor" do
      space = session.request_reference_space("local-floor")
      expect(space).to be_a(WebXR::ReferenceSpace)
    end

    it "returns a BoundedReferenceSpace for bounded-floor" do
      space = session.request_reference_space("bounded-floor")
      expect(space).to be_a(WebXR::BoundedReferenceSpace)
    end
  end

  describe "#on" do
    it "accepts event handlers" do
      expect { session.on(:select) { } }.not_to raise_error
    end
  end
end
