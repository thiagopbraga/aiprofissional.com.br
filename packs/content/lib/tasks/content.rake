namespace :content do
  desc <<~DESC
    Import Markdown files as posts (drafts by default).
      bin/rails content:import DIR=~/exports/notion
      Options: CATEGORY=livros STATUS=published UPDATE=1 DRY_RUN=1
  DESC
  task import: :environment do
    dir = File.expand_path(ENV.fetch("DIR"))
    files = Dir[File.join(dir, "**", "*.{md,markdown}")].sort
    abort "Nenhum arquivo .md em #{dir}" if files.empty?

    importer = Content::Importer.new(
      category: ENV.fetch("CATEGORY", "artigos"),
      status: ENV.fetch("STATUS", "draft"),
      update: ENV["UPDATE"].present?,
      dry_run: ENV["DRY_RUN"].present?
    )

    results = importer.import(files)
    results.each do |result|
      puts [ result.action.to_s.ljust(8), result.file, result.slug && "→ #{result.slug}", result.message ].compact.join("  ")
      result.warnings.each { |warning| puts "          ⚠ #{warning}" }
    end
    puts "\n#{results.group_by(&:action).transform_values(&:size).map { |action, count| "#{action}: #{count}" }.join(", ")}"
    puts "(simulação, nada foi gravado)" if ENV["DRY_RUN"].present?
  end
end
