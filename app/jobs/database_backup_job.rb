# Daily copy of the main SQLite database (posts, subscribers, admin users)
# into storage/backups, which lives in the Kamal volume. Uses VACUUM INTO, so
# the copy is consistent even while the app is writing. Keeps the newest KEEP files.
# When R2 is configured, OffsiteBackupJob then sends the copy off the server.
# See docs/deploy.md ("Backups").
class DatabaseBackupJob < ApplicationJob
  KEEP = 14

  queue_as :default

  def perform(directory: Rails.root.join("storage/backups"), offsite: OffsiteBackup.new)
    FileUtils.mkdir_p(directory)
    target = File.join(directory, "production-#{Time.current.strftime("%Y%m%d-%H%M%S")}.sqlite3")

    ActiveRecord::Base.connection.execute("VACUUM INTO #{ActiveRecord::Base.connection.quote(target)}")
    prune(directory)
    OffsiteBackupJob.perform_later(target) if offsite.configured?
    Rails.logger.tagged("backup").info("database backup written to #{target}")
    target
  end

  private
    def prune(directory)
      backups = Dir[File.join(directory, "production-*.sqlite3")].sort
      FileUtils.rm(backups.first(backups.size - KEEP)) if backups.size > KEEP
    end
end
