require "csv"

module Newsletter
  module Admin
    class SubscribersController < ApplicationController
      include Identity::Authentication

      layout "admin"

      def index
        @counts = Subscriber.group(:status).count
        @subscribers = Subscriber.order(created_at: :desc).limit(200)

        respond_to do |format|
          format.html
          format.csv do
            csv = CSV.generate do |rows|
              rows << %w[email status confirmed_at]
              Subscriber.confirmed.order(:confirmed_at).each { |s| rows << [ s.email_address, s.status, s.confirmed_at&.iso8601 ] }
            end
            send_data csv, filename: "newsletter-#{Date.current.iso8601}.csv"
          end
        end
      end
    end
  end
end
