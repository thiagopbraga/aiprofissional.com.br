require "test_helper"

class Content::ImportTest < ActiveSupport::TestCase
  DIR = Rails.root.join("packs/content/test/fixtures/files/import")

  def import(name, **options)
    import = Content::Import.new(files: [ DIR.join(name).to_s ], **options)
    assert import.save, import.errors.full_messages.to_sentence
    import.results.first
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

  test "dry run writes nothing: no posts, tags or taggings, also when updating" do
    import("site.md")
    post = Content::Post.find_by!(slug: "resumo-designing-ml-systems")
    post.update!(tag_list: "editada")

    assert_no_difference [ -> { Content::Post.count }, -> { Content::Tag.count }, -> { Content::Tagging.count } ] do
      assert_equal :created, import("gdocs.md", dry_run: true).action
      assert_equal :updated, import("site.md", dry_run: true, update: true).action
    end
    assert_equal "editada", post.reload.tag_list
  end

  test "tags are not changed when the post fails to save" do
    import("site.md")
    post = Content::Post.find_by!(slug: "resumo-designing-ml-systems")
    post.update!(tag_list: "original")
    file = upload("---\ntitle: x\nslug: resumo-designing-ml-systems\ntags: [nova]\nsource_url: nao-e-url\n---\ntexto")

    assert_no_difference -> { Content::Tag.count } do
      result = Content::Import.new(files: [ file ], update: true).tap(&:save).results.first
      assert_equal :invalid, result.action
    end
    assert_equal "original", post.reload.tag_list
  end

  test "the form's draft wins over the file's status; published respects drafts in the file" do
    import("notas_soltas.md", status: "draft")
    assert Content::Post.find_by!(slug: "notas-soltas").draft?

    file = upload("---\ntitle: Publicado no site\nstatus: published\n---\ntexto")
    Content::Import.new(files: [ file ], status: "draft").save
    assert Content::Post.find_by!(slug: "publicado-no-site").draft?

    file = upload("---\ntitle: Rascunho no site\ndraft: true\n---\ntexto")
    Content::Import.new(files: [ file ], status: "published").save
    assert Content::Post.find_by!(slug: "rascunho-no-site").draft?
  end

  test "validates files" do
    assert_not Content::Import.new(files: []).save
    too_many = Array.new(Content::Import::MAX_FILES + 1) { DIR.join("gdocs.md").to_s }
    assert_not Content::Import.new(files: too_many).valid?
    big = upload("a" * (Content::Import::MAX_FILE_SIZE + 1))
    assert_not Content::Import.new(files: [ big ]).valid?
  end

  test "invalid YAML is reported, not raised" do
    import = Content::Import.new(files: [ upload("---\ntitle: [quebrado\n---\ntexto"), upload("\xFF\xFE".b), upload("---\n- lista\n---\ntexto") ])
    import.save

    assert_equal %i[invalid invalid invalid], import.results.map(&:action)
  end

  private
    def upload(content, name = "arquivo.md")
      Rack::Test::UploadedFile.new(StringIO.new(content), "text/markdown", original_filename: name)
    end
end
