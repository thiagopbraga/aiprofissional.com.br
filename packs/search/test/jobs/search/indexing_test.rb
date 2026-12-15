require "test_helper"

class Search::IndexingTest < ActiveJob::TestCase
  test "publishing, updating and removing a post keeps the index in sync" do
    post = content_posts(:draft)

    perform_enqueued_jobs { post.update!(status: "published") }
    assert_equal [ post.id ], Search::Entry.search("agentes").map(&:post_id)

    perform_enqueued_jobs { post.update!(title: "Rascunho sobre embeddings") }
    assert_equal [ post.id ], Search::Entry.search("embeddings").map(&:post_id)

    perform_enqueued_jobs { post.update!(status: "draft") }
    assert_empty Search::Entry.search("embeddings")
  end

  test "a scheduled post enters the search when its date arrives" do
    post = content_posts(:scheduled)

    perform_enqueued_jobs(at: Time.current) { post.update!(title: "Agendado sobre avaliação de LLMs", published_at: 1.day.from_now) }
    assert_empty Search::Entry.search("avaliação")

    travel 2.days do
      perform_enqueued_jobs(except: Search::IndexPostJob) # content announces the post
      perform_enqueued_jobs(only: Search::IndexPostJob)
      assert_equal [ post.id ], Search::Entry.search("avaliação").map(&:post_id)
    end
  end
end
