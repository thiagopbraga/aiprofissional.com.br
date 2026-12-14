# Content seeds: the fixed categories, plus a sample post in development.
[
  { name: "Artigos", slug: "artigos", position: 1, description: "Resumos de artigos e papers sobre IA." },
  { name: "Cursos", slug: "cursos", position: 2, description: "Resumos de cursos sobre IA." },
  { name: "Livros", slug: "livros", position: 3, description: "Resumos de livros sobre IA." }
].each do |attributes|
  Content::Category.find_or_create_by!(slug: attributes[:slug]) { |category| category.assign_attributes(attributes) }
end

if Rails.env.development?
  Content::Post.find_or_create_by!(slug: "bem-vindo") do |post|
    post.title = "Bem-vindo ao AI Profissional"
    post.category = Content::Category.find_by!(slug: "artigos")
    post.excerpt = "Post de exemplo criado pelos seeds de desenvolvimento."
    post.body = <<~MARKDOWN
      ## Por que este blog

      Resumos práticos sobre IA para engenheiros de software.

      ```ruby
      puts "Olá, IA!"
      ```
    MARKDOWN
    post.status = "published"
    post.tag_list = "ia, engenharia de software"
  end
end
