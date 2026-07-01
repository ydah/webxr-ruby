# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::CompositionLayer do
  let(:layer) { WebXR::WebGLBinding.new(WebXR::Session.new(mock_session), JS::Object.new({})).create_quad_layer }

  it "exposes common composition layer attributes" do
    expect(layer.opacity).to eq(1.0)
    expect(layer.mip_levels).to eq(1)
    expect(layer.quality).to eq(WebXR::LayerQuality::DEFAULT)
    expect(layer.force_mono_presentation?).to be false
  end

  it "allows writable common attributes" do
    layer.opacity = 0.5
    layer.quality = WebXR::LayerQuality::TEXT_OPTIMIZED
    layer.force_mono_presentation = true

    expect(layer.opacity).to eq(0.5)
    expect(layer.quality).to eq("text-optimized")
    expect(layer.force_mono_presentation?).to be true
  end

  it "registers and removes redraw listeners" do
    callback = layer.on_redraw { }
    expect(callback).to be_a(Proc)
    expect { layer.off_redraw(callback) }.not_to raise_error
  end
end
