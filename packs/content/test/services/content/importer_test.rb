require "test_helper"

class Content::ImporterTest < ActiveSupport::TestCase
  DIR = Rails.root.join("packs/content/test/fixtures/files/import")

  def import(name, **options)
    Content::Importer.new(**options).import([ DIR.join(name) ]).first
  end

  test "personal site file with front matter" do
    result = import("site.md")
    post = Content::Post.find_by!(slug: result.slug)

    assert_equal :created, result.action
    assert_equal "Resumo: Designing ML Systems", post.title
    assert_equal "livros", post.category.slug
    assert post.draft?
    assert_equal Time.zone.local(2025, 3, 10, 9), post.published_at
    assert_equal "mlops, livros", post.tag_list
    assert_equal "Notas do livro da Chip Huyen.", post.excerpt
    assert_equal "Chip Huyen", post.source_author
    assert_equal [ "imagens locais não importadas: img/diag.png" ], result.warnings
  end

  test "Notion export: title from heading, id stripped, properties read and removed" do
    result = import("Prompting para devs 1a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d.md")
    post = Content::Post.find_by!(slug: "prompting-para-devs")

    assert_equal "Prompting para devs", post.title
    assert_equal "ia, prompts", post.tag_list
    assert_equal Time.zone.local(2025, 3, 12), post.published_at
    assert_equal "Conteúdo do Notion.", post.body
    assert_equal :created, result.action
  end

  test "Google Docs export: title from the first heading" do
    import("gdocs.md")
    post = Content::Post.find_by!(slug: "agentes-com-llm")

    assert_equal "Texto do Google Docs.", post.body
    assert_equal "artigos", post.category.slug
  end

  test "falls back to the file name and to the default category" do
    import("notas_soltas.md", category: "livros", status: "published")
    post = Content::Post.find_by!(slug: "notas-soltas")

    assert_equal "notas soltas", post.title
    assert_equal "livros", post.category.slug
    assert post.published?
  end

  test "skips existing slugs unless update is on" do
    import("gdocs.md")
    Content::Post.find_by!(slug: "agentes-com-llm").update!(body: "editado no admin")

    assert_equal :skipped, import("gdocs.md").action
    assert_equal "editado no admin", Content::Post.find_by!(slug: "agentes-com-llm").body

    assert_equal :updated, import("gdocs.md", update: true).action
    assert_equal "Texto do Google Docs.", Content::Post.find_by!(slug: "agentes-com-llm").body
  end

  test "dry run writes nothing" do
    assert_no_difference -> { Content::Post.count } do
      assert_equal :created, import("site.md", dry_run: true).action
    end
  end

  test "invalid YAML is reported, not raised" do
    file = Rack::Test::UploadedFile.new(StringIO.new("---\ntitle: [quebrado\n---\ntexto"), "text/markdown", original_filename: "ruim.md")
    result = Content::Importer.new.import([ file ]).first

    assert_equal :invalid, result.action
  end
end
