module Newsletter
  class Subscriber < ApplicationRecord
    CONFIRMATION_EXPIRES_IN = 3.days
    # At most one confirmation e-mail per address in this window, so the form
    # can't be used to flood someone's inbox.
    CONFIRMATION_RESEND_INTERVAL = 1.hour

    enum :status, { pending: "pending", confirmed: "confirmed", unsubscribed: "unsubscribed" }, default: "pending"

    normalizes :email_address, with: ->(email) { email.strip.downcase }
    validates :email_address, presence: true, uniqueness: true, length: { maximum: 254 },
      format: { with: URI::MailTo::EMAIL_REGEXP }

    # The confirmation link stops working once it has been used.
    generates_token_for :confirmation, expires_in: CONFIRMATION_EXPIRES_IN do
      confirmed_at
    end
    generates_token_for :unsubscribe

    # Returns true when a confirmation e-mail should be sent.
    def request_subscription
      return false if confirmed? || confirmation_recently_sent?

      update!(status: "pending", unsubscribed_at: nil, confirmation_sent_at: Time.current)
      true
    end

    def confirm!
      return if confirmed?

      update!(status: "confirmed", confirmed_at: Time.current, unsubscribed_at: nil)
      Shared::Events.publish("newsletter.subscriber_confirmed", subscriber_id: id)
    end

    def unsubscribe!
      return if unsubscribed?

      update!(status: "unsubscribed", unsubscribed_at: Time.current)
      Shared::Events.publish("newsletter.subscriber_unsubscribed", subscriber_id: id)
    end

    private
      def confirmation_recently_sent?
        confirmation_sent_at.present? && confirmation_sent_at > CONFIRMATION_RESEND_INTERVAL.ago
      end
  end
end
