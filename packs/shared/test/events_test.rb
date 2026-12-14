require "test_helper"

class Shared::EventsTest < ActiveSupport::TestCase
  teardown do
    Shared::Events.unsubscribe("test.happened", subscriber: :good)
    Shared::Events.unsubscribe("test.happened", subscriber: :broken)
  end

  test "delivers the payload to subscribers" do
    received = nil
    Shared::Events.subscribe("test.happened", subscriber: :good) { |payload| received = payload }

    Shared::Events.publish("test.happened", id: 42)

    assert_equal({ id: 42 }, received)
  end

  test "a failing subscriber does not affect the publisher or other subscribers" do
    received = nil
    Shared::Events.subscribe("test.happened", subscriber: :broken) { raise "boom" }
    Shared::Events.subscribe("test.happened", subscriber: :good) { |payload| received = payload }

    assert_nothing_raised { Shared::Events.publish("test.happened", id: 1) }
    assert_equal({ id: 1 }, received)
  end

  test "subscribing twice with the same subscriber replaces the handler" do
    calls = 0
    2.times { Shared::Events.subscribe("test.happened", subscriber: :good) { calls += 1 } }

    Shared::Events.publish("test.happened")

    assert_equal 1, calls
  end
end
