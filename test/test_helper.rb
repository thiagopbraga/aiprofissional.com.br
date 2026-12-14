ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

# Test support files that packs share (e.g. Identity's sign_in_as).
Dir[Rails.root.join("packs/*/test/support/**/*.rb")].each { |file| require file }

module ActiveSupport
  class TestCase
    parallelize(workers: :number_of_processors)

    # Each pack keeps its own fixtures next to its tests.
    self.fixture_paths = [ Rails.root.join("test/fixtures"), *Dir[Rails.root.join("packs/*/test/fixtures")] ]
    fixtures :all
  end
end
