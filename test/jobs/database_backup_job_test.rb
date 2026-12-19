require "test_helper"

class DatabaseBackupJobTest < ActiveJob::TestCase
  # VACUUM INTO cannot run inside the per-test transaction.
  self.use_transactional_tests = false

  test "writes a readable copy of the database and keeps only the newest backups" do
    Dir.mktmpdir do |dir|
      DatabaseBackupJob::KEEP.times { |i| FileUtils.touch(File.join(dir, "production-2000010#{i.to_s.rjust(2, "0")}.sqlite3")) }

      target = DatabaseBackupJob.perform_now(directory: dir, offsite: OffsiteBackup.new(config: {}))

      db = SQLite3::Database.new(target)
      assert_equal 1, db.get_first_value("SELECT count(*) FROM content_posts WHERE slug = 'prompt-engineering-para-devs'")
      db.close

      backups = Dir[File.join(dir, "production-*.sqlite3")]
      assert_equal DatabaseBackupJob::KEEP, backups.size
      assert_includes backups, target
      assert_no_enqueued_jobs only: OffsiteBackupJob
    end
  end

  test "queues the offsite copy when r2 is configured" do
    offsite = OffsiteBackup.new(config: { account_id: "acc", access_key_id: "key", secret_access_key: "secret", bucket: "backups" })

    Dir.mktmpdir do |dir|
      target = DatabaseBackupJob.perform_now(directory: dir, offsite: offsite)

      assert_enqueued_with job: OffsiteBackupJob, args: [ target ]
    end
  end
end
