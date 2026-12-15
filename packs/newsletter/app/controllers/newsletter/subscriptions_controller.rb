module Newsletter
  class SubscriptionsController < ApplicationController
    GENERIC_NOTICE = "Quase lá! Enviamos um link de confirmação para o seu e-mail."

    rate_limit to: 5, within: 10.minutes, only: :create,
      with: -> { redirect_back_or_to root_path, alert: "Muitas tentativas. Tente novamente mais tarde." }

    def create
      # Honeypot: bots fill every field, people never see this one.
      return redirect_back_or_to(root_path, notice: GENERIC_NOTICE) if params[:website].present?

      subscriber = Subscriber.find_or_initialize_by(email_address: params[:email_address].to_s.strip.downcase)
      if subscriber.valid? || subscriber.persisted?
        SubscriptionMailer.confirmation(subscriber).deliver_later if subscriber.request_subscription
        # Same answer for new and existing e-mails, so the list can't be probed.
        redirect_back_or_to root_path, notice: GENERIC_NOTICE
      else
        redirect_back_or_to root_path, alert: "Informe um e-mail válido."
      end
    end
  end
end
