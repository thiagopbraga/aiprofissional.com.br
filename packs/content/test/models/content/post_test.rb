require "test_helper"

class Content::PostTest < ActiveSupport::TestCase
  def build_post(**attributes)
    Content::Post.new({ title: "Resumo de Clean Code", body: "Texto", category: content_categories(:livros) }.merge(attributes))
  end

  test "generates a unique slug from the title" do
    first = build_post
    first.save!
    second = build_post
    second.save!

    assert_equal "resumo-de-clean-code", first.slug
    assert_equal "resumo-de-clean-code-2", second.slug
  end

  test "rejects an invalid slug" do
    assert_not build_post(slug: "Não Vale").valid?
  end

  test "live only includes published posts whose date has arrived" do
    assert_equal [ content_posts(:published) ], Content::Post.live.to_a
  end

  test "sets published_at when published without a date" do
    post = build_post(status: "published")
    post.save!

    assert_in_delta Time.current, post.published_at, 5.seconds
  end

  test "tag_list creates and reuses tags" do
    post = build_post(tag_list: "IA, LLM, ia")
    post.save!

    assert_equal %w[IA LLM], post.tags.map(&:name)
    assert_equal "IA, LLM", post.tag_list
  end

  test "reading time is at least one minute" do
    assert_equal 1, build_post(body: "curto").reading_time_minutes
    assert_equal 3, build_post(body: "palavra " * 450).reading_time_minutes
  end

  test "publishes lifecycle events" do
    events = capture_events("content.post_published", "content.post_updated", "content.post_removed") do
      post = build_post
      post.save!
      post.update!(status: "published")
      post.update!(title: "Novo título")
      post.update!(status: "draft")
      post.update!(status: "published")
      post.destroy!
    end

    assert_equal %w[content.post_published content.post_updated content.post_removed content.post_published content.post_removed], events
  end

  private
    def capture_events(*names)
      events = []
      names.each { |name| Shared::Events.subscribe(name, subscriber: :test) { events << name } }
      yield
      events
    ensure
      names.each { |name| Shared::Events.unsubscribe(name, subscriber: :test) }
    end
end
