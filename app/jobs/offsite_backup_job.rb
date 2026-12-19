# Uploads one backup file written by DatabaseBackupJob to R2. Runs as its own
# job so a network failure retries the upload without redoing the local copy.
class OffsiteBackupJob < ApplicationJob
  queue_as :default

  retry_on OffsiteBackup::UploadError, wait: :polynomially_longer, attempts: 5

  def perform(path)
    key = OffsiteBackup.new.upload(path)
    Rails.logger.tagged("backup").info("offsite copy uploaded to r2:#{key}")
  end
end
