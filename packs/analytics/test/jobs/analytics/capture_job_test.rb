require "test_helper"

class Analytics::CaptureJobTest < ActiveJob::TestCase
  teardown { Analytics.config.project_key = nil }

  test "domain events are forwarded only when analytics is configured" do
    assert_no_enqueued_jobs(only: Analytics::CaptureJob) do
      Shared::Events.publish("search.performed", query: "rag", results: 2)
    end

    Analytics.config.project_key = "phc_test"
    assert_enqueued_with(job: Analytics::CaptureJob, args: [ "search_performed", { query: "rag", results: 2, module: "search" } ]) do
      Shared::Events.publish("search.performed", query: "rag", results: 2)
    end
  end

  test "does nothing when disabled" do
    assert_nothing_raised { Analytics::CaptureJob.perform_now("post_published", {}) }
  end
end
