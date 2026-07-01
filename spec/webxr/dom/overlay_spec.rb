# frozen_string_literal: true

require "spec_helper"

RSpec.describe WebXR::DOM do
  it "registers and removes beforexrselect handlers" do
    root = JS::Object.new({
      "addEventListener" => ->(event, callback) { },
      "removeEventListener" => ->(event, callback) { }
    })

    callback = described_class.on_before_xr_select(root) { }

    expect(callback).to be_a(JS::Object)
    expect { described_class.remove_before_xr_select(root, callback) }.not_to raise_error
  end
end
