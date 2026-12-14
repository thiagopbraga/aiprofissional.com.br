xml.instruct! :xml, version: "1.0"
xml.urlset xmlns: "http://www.sitemaps.org/schemas/sitemap/0.9" do
  xml.url { xml.loc root_url }
  xml.url { xml.loc about_url }

  @categories.each do |category|
    xml.url { xml.loc category_url(category) }
  end

  @posts.each do |post|
    xml.url do
      xml.loc post_url(post)
      xml.lastmod post.updated_at.to_date.iso8601
    end
  end
end
