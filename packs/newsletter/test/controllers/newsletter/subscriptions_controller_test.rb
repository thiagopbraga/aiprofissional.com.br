require "test_helper"

class Newsletter::SubscriptionsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  test "the form is in the public layout" do
    get root_path
    assert_select "form[action=?]", newsletter_subscriptions_path
  end

  test "subscribing sends a confirmation e-mail" do
    assert_enqueued_emails 1 do
      post newsletter_subscriptions_path, params: { email_address: "Nova@Example.com" }
    end

    assert_redirected_to root_path
    assert Newsletter::Subscriber.find_by!(email_address: "nova@example.com").pending?
  end

  test "already confirmed e-mails get the same answer and no e-mail" do
    assert_no_enqueued_emails do
      post newsletter_subscriptions_path, params: { email_address: "leitor@example.com" }
    end

    assert_equal Newsletter::SubscriptionsController::GENERIC_NOTICE, flash[:notice]
  end

  test "invalid e-mail" do
    assert_no_difference -> { Newsletter::Subscriber.count } do
      post newsletter_subscriptions_path, params: { email_address: "nope" }
    end
    assert_equal "Informe um e-mail válido.", flash[:alert]
  end

  test "honeypot blocks bots silently" do
    assert_no_difference -> { Newsletter::Subscriber.count } do
      post newsletter_subscriptions_path, params: { email_address: "bot@example.com", website: "http://spam" }
    end
  end

  test "confirming with a valid token" do
    subscriber = newsletter_subscribers(:pending)

    get confirm_newsletter_subscription_path(subscriber.generate_token_for(:confirmation))

    assert_redirected_to root_path
    assert subscriber.reload.confirmed?
  end

  test "confirming with an invalid token" do
    get confirm_newsletter_subscription_path("invalid")
    assert_equal "Link de confirmação inválido ou expirado. Inscreva-se de novo.", flash[:alert]
  end

  test "unsubscribing" do
    subscriber = newsletter_subscribers(:confirmed)
    token = subscriber.generate_token_for(:unsubscribe)

    get newsletter_unsubscribe_path(token)
    assert_response :success

    post newsletter_unsubscribe_path(token)
    assert_redirected_to root_path
    assert subscriber.reload.unsubscribed?
  end
end
