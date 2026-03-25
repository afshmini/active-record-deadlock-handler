# frozen_string_literal: true

require "spec_helper"

RSpec.describe ActiveRecordDeadlockHandler::ConnectionAdapterPatch do
  # Build a minimal fake adapter that mimics DatabaseStatements#transaction
  let(:adapter_class) do
    Class.new do
      attr_reader :open_transactions, :transaction_calls

      def initialize(open_transactions: 0)
        @open_transactions = open_transactions
        @transaction_calls = 0
      end

      def transaction(**_options, &block)
        @transaction_calls += 1
        block.call
      end

      prepend ActiveRecordDeadlockHandler::ConnectionAdapterPatch
    end
  end

  let(:config) do
    ActiveRecordDeadlockHandler::Configuration.new.tap do |c|
      c.max_retries = 2
      c.base_delay    = 0.001
      c.jitter_factor = 0.0
    end
  end

  before do
    allow(ActiveRecordDeadlockHandler).to receive(:configuration).and_return(config)
    allow(ActiveRecordDeadlockHandler::RetryExecutor).to receive(:sleep)
  end

  describe "#transaction at top level (open_transactions == 0)" do
    let(:adapter) { adapter_class.new(open_transactions: 0) }

    it "wraps in retry logic and retries on deadlock" do
      calls = 0
      adapter.transaction do
        calls += 1
        raise ActiveRecord::Deadlocked, "deadlock" if calls < 2
      end
      expect(calls).to eq(2)
      # transaction is re-entered for each retry
      expect(adapter.transaction_calls).to eq(2)
    end
  end

  describe "#transaction nested (open_transactions > 0)" do
    let(:adapter) { adapter_class.new(open_transactions: 1) }

    it "passes through without wrapping in retry logic" do
      expect(ActiveRecordDeadlockHandler::RetryExecutor).not_to receive(:run)
      adapter.transaction { :ok }
    end

    it "lets deadlock propagate up to the outer retry loop" do
      expect do
        adapter.transaction { raise ActiveRecord::Deadlocked, "deadlock" }
      end.to raise_error(ActiveRecord::Deadlocked)
    end
  end
end
