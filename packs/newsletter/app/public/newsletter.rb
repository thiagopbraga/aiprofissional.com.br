# Newsletter module. Public API: the subscription form partial
# ("newsletter/subscriptions/form"). Events published:
#   newsletter.subscriber_confirmed     { subscriber_id: }
#   newsletter.subscriber_unsubscribed  { subscriber_id: }
module Newsletter
  def self.table_name_prefix = "newsletter_"
  def self.use_relative_model_naming? = true
end
