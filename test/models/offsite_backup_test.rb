require "test_helper"
require "aws-sdk-s3"

class OffsiteBackupTest < ActiveSupport::TestCase
  CONFIG = { account_id: "acc", access_key_id: "key", secret_access_key: "secret", bucket: "backups" }.freeze

  test "is configured only when every r2 setting is present" do
    assert OffsiteBackup.new(config: CONFIG).configured?
    assert_not OffsiteBackup.new(config: CONFIG.merge(bucket: "")).configured?
    assert_not OffsiteBackup.new(config: {}).configured?
  end

  test "uploads the file under the database prefix" do
    client = Aws::S3::Client.new(stub_responses: true)

    Tempfile.create([ "production-20261220-040000", ".sqlite3" ]) do |file|
      file.write("backup")
      file.flush

      key = OffsiteBackup.new(config: CONFIG, client: client).upload(file.path)

      assert_equal "database/#{File.basename(file.path)}", key
      request = client.api_requests.last
      assert_equal :put_object, request[:operation_name]
      assert_equal "backups", request[:params][:bucket]
      assert_equal key, request[:params][:key]
    end
  end

  test "points the client at the account's r2 endpoint" do
    client = OffsiteBackup.new(config: CONFIG).send(:client)

    assert_equal "https://acc.r2.cloudflarestorage.com", client.config.endpoint.to_s
    assert_equal "auto", client.config.region
  end

  test "wraps service errors so the job can retry them" do
    client = Aws::S3::Client.new(stub_responses: { put_object: "ServiceUnavailable" })

    Tempfile.create("backup") do |file|
      assert_raises(OffsiteBackup::UploadError) do
        OffsiteBackup.new(config: CONFIG, client: client).upload(file.path)
      end
    end
  end
end
