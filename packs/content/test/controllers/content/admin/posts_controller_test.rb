require "test_helper"

class Content::Admin::PostsControllerTest < ActionDispatch::IntegrationTest
  test "requires login" do
    get admin_posts_path
    assert_redirected_to new_session_path
  end

  test "lists drafts and published posts" do
    sign_in_as identity_users(:admin)

    get admin_posts_path

    assert_response :success
    assert_select "td", text: "Rascunho sobre agentes"
    assert_select "meta[name=robots][content=?]", "noindex,nofollow"
  end

  test "marks scheduled posts as scheduled" do
    sign_in_as identity_users(:admin)

    get admin_posts_path
    assert_select "tr", text: /Post agendado/ do
      assert_select ".badge-scheduled", text: "Agendado"
    end

    get admin_post_path(content_posts(:scheduled))
    assert_select ".badge-scheduled", text: "Agendado"
    assert_select "a", text: "Ver no blog", count: 0
  end

  test "the admin preview has no AI summary links" do
    sign_in_as identity_users(:admin)

    get admin_post_path(content_posts(:draft))

    assert_response :success
    assert_select ".ai-summary", count: 0
  end

  test "the preview says when readers can't see the post" do
    sign_in_as identity_users(:admin)

    %i[draft scheduled].each do |name|
      get admin_post_path(content_posts(name))
      assert_select "p[role=note]", text: /só quem está logado vê/
    end

    get admin_post_path(content_posts(:published))
    assert_select "p[role=note]", count: 0
  end

  test "the preview of a draft requires login" do
    get admin_post_path(content_posts(:draft))
    assert_redirected_to new_session_path
  end

  test "creates a post" do
    sign_in_as identity_users(:admin)

    assert_difference -> { Content::Post.count } do
      post admin_posts_path, params: { post: {
        title: "Resumo: AI Engineering", category_id: content_categories(:livros).id,
        status: "published", body: "## Capítulo 1", tag_list: "livros, ia"
      } }
    end

    created = Content::Post.find_by!(slug: "resumo-ai-engineering")
    assert_redirected_to admin_post_path(created)
    assert created.published?
    assert_equal %w[livros ia], created.tags.map(&:name)
  end

  test "rerenders the form on invalid input" do
    sign_in_as identity_users(:admin)

    post admin_posts_path, params: { post: { title: "", body: "" } }

    assert_response :unprocessable_entity
  end

  test "previews a draft" do
    sign_in_as identity_users(:admin)

    get admin_post_path(content_posts(:draft))

    assert_response :success
    assert_select "h1", "Rascunho sobre agentes"
  end

  test "updates and deletes a post" do
    sign_in_as identity_users(:admin)
    draft = content_posts(:draft)

    patch admin_post_path(draft), params: { post: { title: "Agentes de IA" } }
    assert_redirected_to admin_post_path(draft)
    assert_equal "Agentes de IA", draft.reload.title

    delete admin_post_path(draft)
    assert_redirected_to admin_posts_path
    assert_not Content::Post.exists?(draft.id)
  end
end
