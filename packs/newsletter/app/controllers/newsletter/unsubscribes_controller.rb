module Newsletter
  # GET shows a confirmation button; POST unsubscribes (also used by
  # one-click List-Unsubscribe in e-mail clients).
  class UnsubscribesController < ApplicationController
    skip_forgery_protection only: :create
    before_action :set_subscriber

    def show
    end

    def create
      @subscriber.unsubscribe!
      redirect_to root_path, notice: "Pronto, você não vai mais receber a newsletter."
    end

    private
      def set_subscriber
        @subscriber = Subscriber.find_by_token_for(:unsubscribe, params[:token])
        redirect_to root_path, alert: "Link inválido." unless @subscriber
      end
  end
end
