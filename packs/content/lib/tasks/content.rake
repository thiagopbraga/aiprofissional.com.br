namespace :content do
  desc <<~DESC
    Import Markdown files as posts (drafts by default).
      bin/rails content:import DIR=~/exports/notion
      Options: CATEGORY=livros STATUS=published UPDATE=1 DRY_RUN=1
  DESC
  task import: :environment do
    dir = File.expand_path(ENV.fetch("DIR"))
    import = Content::Import.new(
      files: Dir[File.join(dir, "**", "*.{md,markdown}")].sort,
      category: ENV.fetch("CATEGORY", Content::Import::DEFAULT_CATEGORY),
      status: ENV.fetch("STATUS", "draft"),
      update: ENV["UPDATE"].present?,
      dry_run: ENV["DRY_RUN"].present?
    )
    abort import.errors.full_messages.to_sentence.presence || "Nenhum arquivo .md em #{dir}" unless import.save

    import.results.each do |result|
      puts [ result.action.to_s.ljust(8), result.file, result.slug && "→ #{result.slug}", result.message ].compact.join("  ")
      result.warnings.each { |warning| puts "          ⚠ #{warning}" }
    end
    puts "\n#{import.results.group_by(&:action).transform_values(&:size).map { |action, count| "#{action}: #{count}" }.join(", ")}"
    puts "(simulação, nada foi gravado)" if import.dry_run
  end
end
