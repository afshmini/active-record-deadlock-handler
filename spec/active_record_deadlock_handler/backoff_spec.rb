# frozen_string_literal: true

require "spec_helper"

RSpec.describe ActiveRecordDeadlockHandler::Backoff do
  let(:config) do
    ActiveRecordDeadlockHandler::Configuration.new.tap do |c|
      c.base_delay         = 0.1
      c.max_delay          = 5.0
      c.backoff_multiplier = 2.0
      c.jitter_factor      = 0.0   # zero jitter for deterministic tests
    end
  end

  describe ".compute" do
    it "returns base_delay on first attempt" do
      expect(described_class.compute(attempt: 1, config: config)).to be_within(0.001).of(0.1)
    end

    it "doubles on second attempt" do
      expect(described_class.compute(attempt: 2, config: config)).to be_within(0.001).of(0.2)
    end

    it "quadruples on third attempt" do
      expect(described_class.compute(attempt: 3, config: config)).to be_within(0.001).of(0.4)
    end

    it "caps at max_delay" do
      config.max_delay = 0.15
      expect(described_class.compute(attempt: 10, config: config)).to be_within(0.001).of(0.15)
    end

    context "with jitter" do
      it "returns a value within jitter range" do
        config.jitter_factor = 0.5
        100.times do
          result = described_class.compute(attempt: 1, config: config)
          expect(result).to be >= 0.1
          expect(result).to be <= 0.15  # 0.1 + 0.1 * 0.5 * 1.0 (max rand)
        end
      end
    end
  end
end
