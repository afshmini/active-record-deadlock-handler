# frozen_string_literal: true

require "spec_helper"

RSpec.describe ActiveRecordDeadlockHandler::RetryExecutor do
  let(:config) do
    ActiveRecordDeadlockHandler::Configuration.new.tap do |c|
      c.max_retries   = 3
      c.base_delay    = 0.001
      c.jitter_factor = 0.0
    end
  end

  before { allow(described_class).to receive(:sleep) }

  def run(&block)
    described_class.run(config: config, &block)
  end

  describe ".run" do
    it "returns the block result on success" do
      result = run { 42 }
      expect(result).to eq(42)
    end

    it "retries on ActiveRecord::Deadlocked and succeeds" do
      calls = 0
      run do
        calls += 1
        raise ActiveRecord::Deadlocked, "deadlock" if calls < 3
        "ok"
      end
      expect(calls).to eq(3)
    end

    it "sleeps between retries" do
      allow(ActiveRecordDeadlockHandler::Backoff).to receive(:compute).and_return(0.05)
      calls = 0
      run do
        calls += 1
        raise ActiveRecord::Deadlocked, "deadlock" if calls < 2
      end
      expect(described_class).to have_received(:sleep).with(0.05).once
    end

    it "raises after max_retries are exhausted" do
      expect do
        run { raise ActiveRecord::Deadlocked, "always deadlock" }
      end.to raise_error(ActiveRecord::Deadlocked)
    end

    it "attempts exactly max_retries + 1 times before raising" do
      calls = 0
      expect do
        run do
          calls += 1
          raise ActiveRecord::Deadlocked, "deadlock"
        end
      end.to raise_error(ActiveRecord::Deadlocked)
      # 1 initial attempt + max_retries retries
      expect(calls).to eq(config.max_retries + 1)
    end

    it "does not reraise when reraise_after_exhaustion is false" do
      config.reraise_after_exhaustion = false
      expect do
        run { raise ActiveRecord::Deadlocked, "deadlock" }
      end.not_to raise_error
    end

    it "does not retry non-deadlock errors" do
      calls = 0
      expect do
        run do
          calls += 1
          raise RuntimeError, "something else"
        end
      end.to raise_error(RuntimeError)
      expect(calls).to eq(1)
    end

    it "invokes callbacks on each deadlock" do
      attempts_received = []
      ActiveRecordDeadlockHandler::Callbacks.register { |attempt:, **| attempts_received << attempt }

      calls = 0
      run do
        calls += 1
        raise ActiveRecord::Deadlocked, "deadlock" if calls < 3
      end

      expect(attempts_received).to eq([1, 2])
    end
  end
end
