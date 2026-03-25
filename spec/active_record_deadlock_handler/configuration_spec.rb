# frozen_string_literal: true

require "spec_helper"

RSpec.describe ActiveRecordDeadlockHandler::Configuration do
  subject(:config) { described_class.new }

  describe "defaults" do
    it { expect(config.max_retries).to eq(3) }
    it { expect(config.base_delay).to eq(0.1) }
    it { expect(config.max_delay).to eq(5.0) }
    it { expect(config.jitter_factor).to eq(0.25) }
    it { expect(config.backoff_multiplier).to eq(2.0) }
    it { expect(config.log_level).to eq(:warn) }
    it { expect(config.auto_patch).to be(true) }
    it { expect(config.reraise_after_exhaustion).to be(true) }
    it { expect(config.logger).to be_nil }
  end

  describe "#validate!" do
    it "passes with valid defaults" do
      expect { config.validate! }.not_to raise_error
    end

    it "raises when max_retries is negative" do
      config.max_retries = -1
      expect { config.validate! }.to raise_error(ArgumentError, /max_retries/)
    end

    it "raises when base_delay is zero" do
      config.base_delay = 0
      expect { config.validate! }.to raise_error(ArgumentError, /base_delay/)
    end

    it "raises when max_delay is less than base_delay" do
      config.base_delay = 1.0
      config.max_delay  = 0.5
      expect { config.validate! }.to raise_error(ArgumentError, /max_delay/)
    end

    it "raises when jitter_factor is out of range" do
      config.jitter_factor = 1.5
      expect { config.validate! }.to raise_error(ArgumentError, /jitter_factor/)
    end

    it "raises when backoff_multiplier is less than 1" do
      config.backoff_multiplier = 0.9
      expect { config.validate! }.to raise_error(ArgumentError, /backoff_multiplier/)
    end
  end
end
