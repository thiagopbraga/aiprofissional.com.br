module Shared
  # In-process event bus between packs (Explicit Communication principle).
  #
  #   Shared::Events.publish("content.post_published", post_id: 1)
  #   Shared::Events.subscribe("content.post_published", subscriber: :search) { |payload| ... }
  #
  # Handlers are isolated (Fail Independence principle): an exception raised by
  # one subscriber is logged and reported, but never reaches the publisher or
  # the other subscribers. Heavy work should be enqueued as a job.
  module Events
    SUFFIX = "aiprofissional"

    @subscriptions = {}
    @mutex = Mutex.new

    class << self
      def publish(name, payload = {})
        ModuleLogger.for(name.to_s.split(".").first).info("event=#{name} payload=#{payload.to_json}")
        ActiveSupport::Notifications.instrument(notification_name(name), payload.dup)
      end

      # Subscribing again with the same name and subscriber replaces the
      # previous handler, which keeps code reloading in development safe.
      def subscribe(name, subscriber:, &handler)
        key = [ name.to_s, subscriber.to_s ]

        @mutex.synchronize do
          ActiveSupport::Notifications.unsubscribe(@subscriptions[key]) if @subscriptions[key]
          @subscriptions[key] = ActiveSupport::Notifications.subscribe(notification_name(name)) do |event|
            run_isolated(name, subscriber, event.payload.except(:exception, :exception_object), &handler)
          end
        end
      end

      def unsubscribe(name, subscriber:)
        @mutex.synchronize do
          subscription = @subscriptions.delete([ name.to_s, subscriber.to_s ])
          ActiveSupport::Notifications.unsubscribe(subscription) if subscription
        end
      end

      private
        def notification_name(name)
          "#{name}.#{SUFFIX}"
        end

        def run_isolated(name, subscriber, payload, &handler)
          handler.call(payload)
        rescue StandardError => error
          ModuleLogger.for(subscriber).error("event=#{name} handler_failed=#{error.class}: #{error.message}")
          Rails.error.report(error, handled: true, context: { event: name.to_s, module: subscriber.to_s })
        end
    end
  end
end
