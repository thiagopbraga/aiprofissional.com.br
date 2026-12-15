require "test_helper"

class Content::PostTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  POST_EVENTS = %w[content.post_published content.post_updated content.post_removed].freeze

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

  test "a failed update does not touch the tags" do
    post = content_posts(:published)
    post.update!(tag_list: "original")

    assert_no_difference -> { Content::Tag.count } do
      assert_not post.update(title: "", tag_list: "nova, outra")
    end

    assert_equal "nova, outra", post.tag_list
    assert_equal "original", post.reload.tag_list
  end

  test "a scheduled post is announced when its date arrives" do
    post = build_post(status: "published", published_at: 2.hours.from_now)

    assert_empty capture_events(*POST_EVENTS) { post.save! }
    assert_enqueued_with(job: Content::GoLiveJob, args: [ post.id, post.published_at ], at: post.published_at)

    events = capture_events(*POST_EVENTS) do
      travel 3.hours do
        perform_enqueued_jobs
      end
    end

    assert_equal %w[content.post_published], events
  end

  test "a job left by a rescheduled post does nothing" do
    post = build_post(status: "published", published_at: 2.hours.from_now)
    post.save!
    first_date = post.published_at
    post.update!(published_at: 5.hours.from_now)

    events = capture_events(*POST_EVENTS) do
      travel 3.hours do
        Content::GoLiveJob.perform_now(post.id, first_date)
      end
    end

    assert_empty events
  end

  test "moving a live post to the future removes it until the new date" do
    post = content_posts(:published)

    events = capture_events(*POST_EVENTS) { post.update!(published_at: 1.day.from_now) }

    assert_equal %w[content.post_removed], events
  end

  test "editing a scheduled post does not announce it twice" do
    post = build_post(status: "published", published_at: 2.hours.from_now)
    post.save!
    post.update!(title: "Resumo revisado")
    post.update!(excerpt: "Agora com resumo")

    events = capture_events(*POST_EVENTS) do
      travel 3.hours do
        perform_enqueued_jobs
      end
    end

    assert_equal %w[content.post_published], events
  end

  test "changing only the tags of a live post announces an update" do
    post = content_posts(:published)

    events = capture_events(*POST_EVENTS) { post.update!(tag_list: "nova") }

    assert_equal %w[content.post_updated], events
    assert_equal "nova", post.reload.tag_list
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
