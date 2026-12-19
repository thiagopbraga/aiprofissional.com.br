require "test_helper"

class Search::EntryTest < ActiveSupport::TestCase
  Post = Content::Api::PostSummary

  def summary(id:, title:, body: "texto", tags: [])
    Post.new(id: id, title: title, slug: "post-#{id}", excerpt: "", body: body, body_text: body, published_at: Time.current,
      category_name: "Artigos", tag_names: tags, path: "/artigos/post-#{id}")
  end

  setup do
    Search::Entry.index(summary(id: 1, title: "Guia de RAG", body: "Retrieval augmented generation na prática"))
    Search::Entry.index(summary(id: 2, title: "Agentes autônomos", body: "Como avaliar agentes com RAG", tags: [ "avaliação" ]))
  end

  test "finds posts by words, ignoring accents and using prefixes" do
    assert_equal [ 2 ], Search::Entry.search("autonomo").map(&:post_id)
    assert_equal [ 2 ], Search::Entry.search("avalia").map(&:post_id)
  end

  test "ranks title matches first" do
    assert_equal [ 1, 2 ], Search::Entry.search("rag").map(&:post_id)
  end

  test "highlights the match in the snippet" do
    assert_includes Search::Entry.search("retrieval").first.snippet, "<mark>Retrieval</mark>"
  end

  test "survives FTS syntax characters in the query" do
    assert_nothing_raised { Search::Entry.search(%(rag" OR -agentes: *)) }
    assert_empty Search::Entry.search("  -- ")
  end

  test "reindexing replaces the previous entry" do
    Search::Entry.index(summary(id: 1, title: "Guia de embeddings"))

    assert_empty Search::Entry.search("guia rag")
    assert_equal [ 1 ], Search::Entry.search("embeddings").map(&:post_id)
  end

  test "remove" do
    Search::Entry.remove(1)
    assert_equal [ 2 ], Search::Entry.search("rag").map(&:post_id)
  end
end
