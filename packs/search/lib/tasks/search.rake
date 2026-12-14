namespace :search do
  desc "Rebuild the search index from every published post"
  task reindex: :environment do
    Search::Entry.delete_all
    posts = Content::Api.published_posts
    posts.each { |post| Search::Entry.index(post) }
    puts "#{posts.size} posts indexados."
  end
end
