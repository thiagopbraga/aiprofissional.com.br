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
end
