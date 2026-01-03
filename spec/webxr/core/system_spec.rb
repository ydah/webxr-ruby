# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::System do
  describe ".available?" do
    context "when WebXR is available" do
      before { mock_xr_system(available: true) }

      it "returns true" do
        expect(described_class.available?).to be true
      end
    end

    context "when WebXR is not available" do
      before { mock_xr_system(available: false) }

      it "returns false" do
        expect(described_class.available?).to be false
      end
    end
  end

  describe ".instance" do
    context "when WebXR is available" do
      before { mock_xr_system(available: true) }

      it "returns a System instance" do
        expect(described_class.instance).to be_a(described_class)
      end

      it "returns the same instance on multiple calls" do
        instance1 = described_class.instance
        instance2 = described_class.instance
        expect(instance1).to be(instance2)
      end
    end

    context "when WebXR is not available" do
      before { mock_xr_system(available: false) }

      it "returns nil" do
        expect(described_class.instance).to be_nil
      end
    end
  end

  describe "#session_supported?" do
    before { mock_xr_system(available: true) }

    it "returns true for supported modes" do
      system = described_class.instance
      expect(system.session_supported?("immersive-vr")).to be true
    end
  end

  describe "#request_session" do
    before { mock_xr_system(available: true) }

    it "returns a Session object" do
      system = described_class.instance
      session = system.request_session("immersive-vr")
      expect(session).to be_a(WebXR::Session)
    end

    it "sets the correct mode" do
      system = described_class.instance
      session = system.request_session("immersive-vr")
      expect(session.mode).to eq("immersive-vr")
    end
  end
end
