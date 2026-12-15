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

  test "a second request within the resend interval sends no e-mail" do
    assert_enqueued_emails 1 do
      2.times { post newsletter_subscriptions_path, params: { email_address: "repetido@example.com" } }
    end
    assert_equal Newsletter::SubscriptionsController::GENERIC_NOTICE, flash[:notice]

    travel Newsletter::Subscriber::CONFIRMATION_RESEND_INTERVAL + 1.minute do
      assert_enqueued_emails 1 do
        post newsletter_subscriptions_path, params: { email_address: "repetido@example.com" }
      end
    end
  end

  test "opening the confirmation link only shows a button" do
    subscriber = newsletter_subscribers(:pending)
    token = subscriber.generate_token_for(:confirmation)

    get confirm_newsletter_subscription_path(token)

    assert_response :success
    assert_select "form[action=?][method=post]", confirm_newsletter_subscription_path(token)
    assert subscriber.reload.pending?
  end

  test "confirming with a valid token" do
    subscriber = newsletter_subscribers(:pending)

    post confirm_newsletter_subscription_path(subscriber.generate_token_for(:confirmation))

    assert_redirected_to root_path
    assert subscriber.reload.confirmed?
  end

  test "confirming with an invalid token" do
    post confirm_newsletter_subscription_path("invalid")
    assert_equal "Link de confirmação inválido ou expirado. Inscreva-se de novo.", flash[:alert]

    get confirm_newsletter_subscription_path("invalid")
    assert_redirected_to root_path
  end

  test "old browsers are not blocked" do
    get root_path, headers: { "User-Agent" => "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_13_6) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/13.1.2 Safari/605.1.15" }
    assert_response :success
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
