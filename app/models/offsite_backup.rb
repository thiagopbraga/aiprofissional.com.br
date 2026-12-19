require "aws-sdk-s3"

# Sends a copy of the daily database backup to Cloudflare R2 (S3 API), so the
# backups do not live only on the VPS. Reads the r2 section of the Rails
# credentials; without it, nothing is sent. See docs/deploy.md ("Backups").
class OffsiteBackup
  REQUIRED = %i[account_id access_key_id secret_access_key bucket].freeze
  PREFIX = "database/"

  class UploadError < StandardError; end

  def initialize(config: Rails.application.credentials.r2.to_h, client: nil)
    @config = config.to_h.symbolize_keys
    @client = client
  end

  def configured?
    REQUIRED.all? { |key| @config[key].present? }
  end

  # Uploads the file and returns its key in the bucket.
  def upload(path)
    key = PREFIX + File.basename(path)
    File.open(path, "rb") { |file| client.put_object(bucket: @config[:bucket], key: key, body: file) }
    key
  rescue Aws::Errors::ServiceError, Seahorse::Client::NetworkingError => error
    raise UploadError, "#{key}: #{error.class}: #{error.message}"
  end

  private
    def client
      @client ||= Aws::S3::Client.new(
        endpoint: "https://#{@config[:account_id]}.r2.cloudflarestorage.com",
        region: "auto",
        access_key_id: @config[:access_key_id],
        secret_access_key: @config[:secret_access_key],
        # R2 does not need the SDK's default extra checksums.
        request_checksum_calculation: "when_required",
        response_checksum_validation: "when_required"
      )
    end
end
