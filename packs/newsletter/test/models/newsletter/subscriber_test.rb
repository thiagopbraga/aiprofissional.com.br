require "test_helper"

class Newsletter::SubscriberTest < ActiveSupport::TestCase
  test "normalizes and validates the e-mail" do
    assert_equal "a@b.com", Newsletter::Subscriber.new(email_address: " A@B.com ").email_address
    assert_not Newsletter::Subscriber.new(email_address: "nope").valid?
  end

  test "confirmation token works once and expires" do
    subscriber = newsletter_subscribers(:pending)
    token = subscriber.generate_token_for(:confirmation)

    assert_equal subscriber, Newsletter::Subscriber.find_by_token_for(:confirmation, token)
    subscriber.confirm!
    assert_nil Newsletter::Subscriber.find_by_token_for(:confirmation, token)

    other = Newsletter::Subscriber.create!(email_address: "novo@example.com")
    expired = other.generate_token_for(:confirmation)
    travel 4.days do
      assert_nil Newsletter::Subscriber.find_by_token_for(:confirmation, expired)
    end
  end

  test "confirm and unsubscribe publish events" do
    events = []
    %w[newsletter.subscriber_confirmed newsletter.subscriber_unsubscribed].each do |name|
      Shared::Events.subscribe(name, subscriber: :test) { events << name }
    end

    subscriber = newsletter_subscribers(:pending)
    subscriber.confirm!
    subscriber.confirm!
    subscriber.unsubscribe!

    assert_equal %w[newsletter.subscriber_confirmed newsletter.subscriber_unsubscribed], events
    assert subscriber.unsubscribed?
  ensure
    %w[newsletter.subscriber_confirmed newsletter.subscriber_unsubscribed].each do |name|
      Shared::Events.unsubscribe(name, subscriber: :test)
    end
  end

  test "request_subscription does nothing for confirmed subscribers" do
    assert_not newsletter_subscribers(:confirmed).request_subscription

    subscriber = newsletter_subscribers(:confirmed)
    subscriber.unsubscribe!
    assert subscriber.request_subscription
    assert subscriber.pending?
  end

  test "request_subscription allows one confirmation e-mail per interval" do
    subscriber = Newsletter::Subscriber.create!(email_address: "intervalo@example.com")

    assert subscriber.request_subscription
    assert_not subscriber.request_subscription

    travel Newsletter::Subscriber::CONFIRMATION_RESEND_INTERVAL + 1.second do
      assert subscriber.request_subscription
    end
  end
end
