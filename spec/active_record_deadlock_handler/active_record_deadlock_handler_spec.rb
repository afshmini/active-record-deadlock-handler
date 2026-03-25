# frozen_string_literal: true

require "spec_helper"

RSpec.describe ActiveRecordDeadlockHandler do
  describe ".configure" do
    it "yields the configuration object" do
      described_class.configure do |config|
        config.max_retries = 10
      end
      expect(described_class.configuration.max_retries).to eq(10)
    end

    it "validates configuration and raises on invalid values" do
      expect do
        described_class.configure { |c| c.max_retries = -1 }
      end.to raise_error(ArgumentError)
    end
  end

  describe ".on_deadlock" do
    it "registers a callback" do
      called = false
      described_class.on_deadlock { |**| called = true }
      ActiveRecordDeadlockHandler::Callbacks.run(
        exception: ActiveRecord::Deadlocked.new,
        attempt: 1,
        config: described_class.configuration
      )
      expect(called).to be(true)
    end
  end

  describe ".with_retry" do
    before do
      described_class.configure do |c|
        c.base_delay    = 0.001
        c.jitter_factor = 0.0
        c.max_retries   = 2
      end
      allow(ActiveRecordDeadlockHandler::RetryExecutor).to receive(:sleep)
    end

    it "retries the block on deadlock" do
      calls = 0
      described_class.with_retry do
        calls += 1
        raise ActiveRecord::Deadlocked, "deadlock" if calls < 2
      end
      expect(calls).to eq(2)
    end

    it "raises after retries exhausted" do
      expect do
        described_class.with_retry { raise ActiveRecord::Deadlocked, "deadlock" }
      end.to raise_error(ActiveRecord::Deadlocked)
    end
  end

  describe ".reset_configuration!" do
    it "restores defaults" do
      described_class.configure { |c| c.max_retries = 99 }
      described_class.reset_configuration!
      expect(described_class.configuration.max_retries).to eq(3)
    end
  end
end
