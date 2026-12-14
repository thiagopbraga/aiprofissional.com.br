require "test_helper"

# Guards the State Isolation principle: every table belongs to exactly one
# pack and is named after it (identity_users, content_posts, ...).
class ArchitectureTest < ActiveSupport::TestCase
  setup { Rails.application.eager_load! }

  test "every model lives in a pack namespace and uses its table prefix" do
    models = ApplicationRecord.descendants.reject(&:abstract_class?)
    assert_not_empty models

    models.each do |model|
      pack = model.name.split("::").first
      assert model.name.include?("::"), "#{model.name} must live inside a pack namespace"
      assert model.table_name.start_with?("#{pack.underscore}_"),
        "#{model.name} uses table #{model.table_name}, expected prefix #{pack.underscore}_"
    end
  end

  test "every pack has a package.yml with dependencies enforced" do
    Dir[Rails.root.join("packs/*")].each do |pack_dir|
      config = YAML.load_file(File.join(pack_dir, "package.yml"))
      assert config["enforce_dependencies"], "#{pack_dir} must enforce dependencies"
      assert config["enforce_privacy"], "#{pack_dir} must enforce privacy"
    end
  end
end
