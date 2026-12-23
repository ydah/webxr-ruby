# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::Session do
  let(:js_session) { mock_session("immersive-vr") }
  let(:session) { described_class.new(js_session, mode: "immersive-vr") }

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

  describe "#tracked_sources" do
    it "returns an InputSourceArray" do
      expect(session.tracked_sources).to be_a(WebXR::InputSourceArray)
    end
  end

  describe "#dom_overlay_state" do
    it "returns a DOM overlay state" do
      expect(session.dom_overlay_state).to be_a(WebXR::DOM::OverlayState)
      expect(session.dom_overlay_state.type).to eq("screen")
    end
  end

  describe "#depth_usage" do
    it "returns the active depth usage" do
      expect(session.depth_usage).to eq("cpu-optimized")
    end
  end

  describe "#depth_type" do
    it "returns the active depth type" do
      expect(session.depth_type).to eq("smooth")
      expect(session.depth_active?).to be true
    end
  end

  describe "#max_render_layers" do
    it "returns the maximum render layer count" do
      expect(session.max_render_layers).to eq(16)
    end
  end

  describe "#preferred_reflection_format" do
    it "returns the preferred reflection format" do
      expect(session.preferred_reflection_format).to eq("srgba8")
    end
  end

  describe "#request_reference_space" do
    it "returns a ReferenceSpace for local-floor" do
      space = session.request_reference_space("local-floor")
      expect(space).to be_a(WebXR::ReferenceSpace)
      callback = space.on_reset { }
      expect { space.off_reset(callback) }.not_to raise_error
    end

    it "returns a BoundedReferenceSpace for bounded-floor" do
      space = session.request_reference_space("bounded-floor")
      expect(space).to be_a(WebXR::BoundedReferenceSpace)
    end
  end

  describe "#request_hit_test_source" do
    it "returns a hit test source" do
      space = session.request_reference_space("viewer")
      source = session.request_hit_test_source(space: space)
      expect(source).to be_a(WebXR::AR::HitTestSource)
    end
  end

  describe "#request_hit_test_source_for_transient_input" do
    it "returns a transient input hit test source" do
      source = session.request_hit_test_source_for_transient_input(profile: "generic-touchscreen")
      expect(source).to be_a(WebXR::AR::TransientInputHitTestSource)
    end
  end

  describe "#persistent_anchors" do
    it "returns persistent anchor handles" do
      expect(session.persistent_anchors).to eq(["anchor-1"])
    end
  end

  describe "#restore_persistent_anchor" do
    it "returns an anchor" do
      expect(session.restore_persistent_anchor("anchor-1")).to be_a(WebXR::AR::Anchor)
    end
  end

  describe "#request_light_probe" do
    it "returns a light probe" do
      probe = session.request_light_probe(reflection_format: WebXR::ReflectionFormat::SRGBA8)
      expect(probe).to be_a(WebXR::Lighting::Probe)
      expect(probe.probe_space).to be_a(WebXR::Space)
    end
  end

  describe "#image_trackability" do
    it "returns image trackability values" do
      expect(session.image_trackability).to eq(%w[trackable untrackable])
    end
  end

  describe "#initiate_room_capture" do
    it "delegates to the JS session" do
      expect { session.initiate_room_capture }.not_to raise_error
    end
  end

  describe "#on" do
    it "rejects unknown events" do
      expect { session.on(:selct) { } }.to raise_error(ArgumentError, /selct/)
    end

    it "accepts event handlers" do
      callback = nil
      expect { callback = session.on(:select) { } }.not_to raise_error
      expect { session.off(:select, callback) }.not_to raise_error
    end
  end
end
