module Shared
  # Logs tagged with the owning module (Observability principle), so that
  # `grep "\[content\]" log/production.log` shows a single module's activity.
  module ModuleLogger
    def self.for(module_name)
      Rails.logger.tagged(module_name.to_s)
    end
  end
end
