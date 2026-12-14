xml.instruct! :xml, version: "1.0"
xml.rss version: "2.0", "xmlns:atom": "http://www.w3.org/2005/Atom" do
  xml.channel do
    xml.title ApplicationHelper::SITE_NAME
    xml.description ApplicationHelper::SITE_DESCRIPTION
    xml.link root_url
    xml.language "pt-BR"
    xml.tag! "atom:link", href: feed_url, rel: "self", type: "application/rss+xml"

    @posts.each do |post|
      xml.item do
        xml.title post.title
        xml.description render_markdown(post.body)
        xml.pubDate post.published_at.to_fs(:rfc822)
        xml.link post_url(post)
        xml.guid post_url(post), isPermaLink: true
        xml.category post.category.name
      end
    end
  end
end
