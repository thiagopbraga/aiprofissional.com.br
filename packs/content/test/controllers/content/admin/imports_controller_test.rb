require "test_helper"

class Content::Admin::ImportsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  def upload(name)
    Rack::Test::UploadedFile.new(Rails.root.join("packs/content/test/fixtures/files/import", name), "text/markdown")
  end

  test "requires login" do
    get new_admin_import_path
    assert_redirected_to new_session_path
  end

  test "simulates and then imports uploaded files" do
    sign_in_as identity_users(:admin)
    files = [ upload("gdocs.md"), upload("site.md") ]

    get new_admin_import_path
    assert_response :success
    # With Turbo on, the results below would never show up in the browser.
    assert_select "form[action=?][data-turbo=false]", admin_imports_path

    assert_no_difference -> { Content::Post.count } do
      post admin_imports_path, params: { import: { files: files, category: "artigos", status: "draft", dry_run: "1" } }
    end
    assert_select "h2", "Simulação"

    files = [ upload("gdocs.md"), upload("site.md") ]
    assert_difference -> { Content::Post.count }, 2 do
      post admin_imports_path, params: { import: { files: files, category: "artigos", status: "draft", dry_run: "0" } }
    end
    assert_select "td", text: /img\/diag.png/
    assert_select "a[href=?]", admin_post_path("agentes-com-llm")
  end

  test "a post imported as a draft stays out of every public page" do
    sign_in_as identity_users(:admin)
    perform_enqueued_jobs do
      post admin_imports_path, params: { import: { files: [ upload("site.md") ], status: "draft", dry_run: "0" } }
    end
    draft = Content::Post.find_by!(slug: "resumo-designing-ml-systems")
    assert draft.draft?

    # Even the logged-in admin doesn't see it on the blog.
    get post_path(draft)
    assert_response :not_found

    pages = [ root_path, category_path(draft.category), feed_path, sitemap_path, search_path(q: draft.title) ]
    pages += draft.tags.map { |tag| tag_path(tag) }
    pages.each do |page|
      get page
      assert_response :success, page
      assert_not_includes response.body, post_path(draft), page
    end
  end

  test "asks for files" do
    sign_in_as identity_users(:admin)
    post admin_imports_path, params: { import: { files: [ "" ] } }
    assert_response :unprocessable_entity
    assert_select ".form-errors"
  end
end
