# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::Gamepad do
  let(:gamepad) { described_class.new(mock_gamepad) }

  it "wraps vibration and haptic actuators" do
    expect(gamepad.vibration_actuator).to be_a(WebXR::HapticActuator)
    expect(gamepad.haptic_actuators.first).to be_a(WebXR::HapticActuator)
  end

  it "supports PCM haptics" do
    expect(gamepad.vibration_actuator.play_pcm(JS::Object.new({}))).to be true
  end
end
