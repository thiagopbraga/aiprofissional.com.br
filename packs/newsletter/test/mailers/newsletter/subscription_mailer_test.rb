require "test_helper"

class Newsletter::SubscriptionMailerTest < ActionMailer::TestCase
  test "confirmation" do
    mail = Newsletter::SubscriptionMailer.confirmation(newsletter_subscribers(:pending))

    assert_equal [ "pendente@example.com" ], mail.to
    assert_match "Confirme sua inscrição", mail.subject
    assert_match %r{http://example.com/newsletter/confirmar/\S+}, mail.text_part.body.to_s
  end
end
