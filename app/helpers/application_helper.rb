module ApplicationHelper
  SITE_NAME = "AI Profissional"
  SITE_DESCRIPTION = "Resumos de artigos, cursos e livros sobre inteligência artificial para engenheiros de software."

  def page_title
    [ content_for(:title), SITE_NAME ].compact_blank.join(" · ")
  end

  def page_description
    content_for(:description).presence || SITE_DESCRIPTION
  end

  def canonical_url
    request.base_url + request.path
  end
end
