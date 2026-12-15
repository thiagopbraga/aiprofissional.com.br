module Newsletter
  # GET shows a confirmation button; only the POST confirms. Link scanners in
  # e-mail providers open every link, so a GET must never change state.
  class ConfirmationsController < ApplicationController
    before_action :set_subscriber

    def show
    end

    def create
      @subscriber.confirm!
      redirect_to root_path, notice: "Inscrição confirmada. Obrigado!"
    end

    private
      def set_subscriber
        @subscriber = Subscriber.find_by_token_for(:confirmation, params[:token])
        redirect_to root_path, alert: "Link de confirmação inválido ou expirado. Inscreva-se de novo." unless @subscriber
      end
  end
end
