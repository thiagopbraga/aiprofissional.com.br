module Analytics
  class CaptureJob < ApplicationJob
    queue_as :default
    retry_on PosthogClient::Error, Net::OpenTimeout, Net::ReadTimeout, SocketError, Errno::ECONNREFUSED,
      wait: :polynomially_longer, attempts: 3

    def perform(event, properties = {})
      return unless Analytics.enabled?

      PosthogClient.new.capture(event, properties)
      Shared::ModuleLogger.for(:analytics).info("captured event=#{event}")
    end
  end
end
