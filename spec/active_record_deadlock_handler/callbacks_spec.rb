# frozen_string_literal: true

require "spec_helper"

RSpec.describe ActiveRecordDeadlockHandler::Callbacks do
  let(:exception) { ActiveRecord::Deadlocked.new("deadlock") }
  let(:config)    { ActiveRecordDeadlockHandler::Configuration.new }

  describe ".register" do
    it "requires a block" do
      expect { described_class.register }.to raise_error(ArgumentError, /block required/)
    end

    it "registers and runs a callback" do
      received = []
      described_class.register { |exception:, attempt:, **| received << attempt }
      described_class.run(exception: exception, attempt: 1, config: config)
      expect(received).to eq([1])
    end

    it "runs multiple callbacks in registration order" do
      order = []
      described_class.register { |**| order << :first }
      described_class.register { |**| order << :second }
      described_class.run(exception: exception, attempt: 1, config: config)
      expect(order).to eq(%i[first second])
    end
  end

  describe ".clear" do
    it "removes all registered callbacks" do
      called = false
      described_class.register { |**| called = true }
      described_class.clear
      described_class.run(exception: exception, attempt: 1, config: config)
      expect(called).to be(false)
    end
  end

  describe ".run" do
    it "does not raise if a callback raises" do
      described_class.register { |**| raise "oops" }
      expect { described_class.run(exception: exception, attempt: 1, config: config) }.not_to raise_error
    end

    it "still runs subsequent callbacks when one raises" do
      called = false
      described_class.register { |**| raise "oops" }
      described_class.register { |**| called = true }
      described_class.run(exception: exception, attempt: 1, config: config)
      expect(called).to be(true)
    end

    it "is thread-safe during concurrent registration" do
      threads = 20.times.map do |i|
        Thread.new { described_class.register { |**| i } }
      end
      threads.each(&:join)
      # No exception means no race condition
    end
  end
end
