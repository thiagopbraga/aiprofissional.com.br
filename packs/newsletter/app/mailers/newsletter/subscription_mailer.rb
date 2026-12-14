module Newsletter
  class SubscriptionMailer < ApplicationMailer
    def confirmation(subscriber)
      @confirm_url = confirm_newsletter_subscription_url(subscriber.generate_token_for(:confirmation))
      mail to: subscriber.email_address, subject: "Confirme sua inscrição na newsletter do AI Profissional"
    end
  end
end
