require "yaml"

module Content
  # A batch of Markdown files turned into posts. Old content comes from several
  # places (Notion, Google Docs, the personal site), so each file is read with
  # whatever metadata it carries; see docs/import.md for the formats.
  class Import
    include ActiveModel::Model
    include ActiveModel::Attributes

    DEFAULT_CATEGORY = "artigos"
    MAX_FILES = 100
    MAX_FILE_SIZE = 1.megabyte

    NOTION_ID = /\s+[0-9a-f]{32}\z/i
    NOTION_PROPERTY = /\A(Tags|Category|Categoria|Created|Date|Data|Status|Source|Fonte|URL|Author|Autor):\s*(.+)\z/i
    NOTION_KEYS = { "categoria" => "category", "data" => "date", "fonte" => "source" }.freeze
    LOCAL_IMAGE = /!\[[^\]]*\]\((?!https?:\/\/)([^)\s]+)/
    PT_MONTHS = %w[janeiro fevereiro março abril maio junho julho agosto setembro outubro novembro dezembro]
      .zip(Date::MONTHNAMES.compact).to_h.freeze

    Result = Data.define(:file, :action, :slug, :title, :message, :warnings)

    # Raised for files that can't be read as a post; reported per file.
    class InvalidFile < StandardError; end

    attribute :category, :string, default: DEFAULT_CATEGORY
    attribute :status, :string, default: "draft"
    attribute :update, :boolean, default: false
    attribute :dry_run, :boolean, default: false

    attr_reader :files, :results

    validates :files, presence: true
    validates :status, inclusion: { in: Post.statuses.keys }
    validate :files_within_limits

    # Uploads (respond to #original_filename) or paths.
    def files=(value)
      @files = Array(value).select { |file| file.respond_to?(:original_filename) || file.is_a?(String) || file.is_a?(Pathname) }
        .reject { |file| file.is_a?(String) && file.blank? }
    end

    def save
      return false unless valid?

      @results = files.map { |file| import_file(file) }
      true
    end

    private
      def files_within_limits
        errors.add(:files, :too_long, count: MAX_FILES) if Array(files).size > MAX_FILES
        Array(files).each do |file|
          errors.add(:files, "#{file_name(file)} tem mais de 1 MB") if file_size(file) > MAX_FILE_SIZE
        end
      end

      def import_file(file)
        name = file_name(file)
        attributes, tag_names, warnings = parse(name, read(file))
        post = Post.find_or_initialize_by(slug: attributes[:slug].presence || attributes[:title].to_s.parameterize)

        if post.persisted? && !update
          return Result.new(file: name, action: :skipped, slug: post.slug, title: post.title, message: "já existe", warnings: warnings)
        end

        action = post.persisted? ? :updated : :created
        post.assign_attributes(attributes.except(:slug))

        # Tags are only touched after the decision to write: assigning them
        # creates tags and, on an existing post, saves the taggings right away.
        if dry_run
          return Result.new(file: name, action: post.valid? ? action : :invalid, slug: post.slug, title: post.title,
            message: post.errors.full_messages.to_sentence.presence, warnings: warnings)
        end

        Post.transaction do
          post.save!
          post.update!(tag_list: tag_names) if tag_names
        end
        Result.new(file: name, action: action, slug: post.slug, title: post.title, message: nil, warnings: warnings)
      rescue ActiveRecord::RecordInvalid => error
        Result.new(file: name, action: :invalid, slug: post&.slug, title: post&.title, message: error.record.errors.full_messages.to_sentence, warnings: warnings || [])
      rescue InvalidFile, Psych::Exception => error
        Rails.error.report(error, handled: true, context: { file: name })
        Result.new(file: name, action: :invalid, slug: nil, title: nil, message: error.message, warnings: [])
      end

      def file_name(file)
        file.respond_to?(:original_filename) ? file.original_filename : File.basename(file.to_s)
      end

      def file_size(file)
        file.respond_to?(:size) ? file.size : File.size(file.to_s)
      end

      def read(file)
        text = file.respond_to?(:read) ? file.read : File.binread(file.to_s)
        text = text.dup.force_encoding(Encoding::UTF_8)
        raise InvalidFile, "o arquivo não está em UTF-8" unless text.valid_encoding?

        text.delete_prefix("﻿").gsub("\r\n", "\n")
      end

      def parse(name, raw)
        front_matter, body = split_front_matter(raw)
        title = front_matter["title"]
        title, body = extract_heading(body) if title.blank?
        title = title.presence || File.basename(name, ".*").sub(NOTION_ID, "").tr("_", " ").strip
        properties, body = extract_notion_properties(body) if front_matter.empty?
        meta = front_matter.merge(properties || {})

        attributes = {
          title: title.to_s.strip,
          slug: meta["slug"].to_s.parameterize.presence,
          body: body.strip,
          excerpt: (meta["excerpt"] || meta["description"] || meta["summary"]).to_s.strip.first(300).presence,
          category: category_for(meta["category"] || Array(meta["categories"]).first),
          status: status_for(meta),
          # The original date is kept on purpose: migrated posts stay in their
          # real chronological place instead of all showing up as new.
          published_at: date_for(meta["date"] || meta["published_at"] || meta["created"]),
          source_title: meta["source_title"].presence,
          source_author: (meta["source_author"] || meta["author"] || meta["autor"]).presence,
          source_url: (meta["source_url"] || meta["source"] || meta["fonte"] || meta["url"]).presence
        }

        [ attributes, tags_for(meta["tags"]), warnings_for(body) ]
      end

      def split_front_matter(text)
        match = text.match(/\A---\s*\n(.*?)\n---\s*\n?(.*)\z/m)
        return [ {}, text ] unless match

        data = YAML.safe_load(match[1], permitted_classes: [ Date, Time ]) || {}
        raise InvalidFile, "front matter não é um mapa chave: valor" unless data.is_a?(Hash)

        [ data.transform_keys { |key| key.to_s.downcase }, match[2] ]
      end

      def extract_heading(body)
        lines = body.lines
        index = lines.index { |line| line.strip.present? }
        return [ nil, body ] unless index && lines[index].start_with?("# ")

        [ lines[index].delete_prefix("# ").strip, (lines[0...index] + lines[(index + 1)..]).join ]
      end

      def extract_notion_properties(body)
        lines = body.lines
        properties = {}
        lines.shift while lines.first&.strip&.empty?
        while (line = lines.first) && (match = line.strip.match(NOTION_PROPERTY))
          key = NOTION_KEYS.fetch(match[1].downcase, match[1].downcase)
          properties[key] = match[2].strip
          lines.shift
        end
        [ properties, lines.join ]
      end

      def category_for(value)
        slug = value.to_s.parameterize.presence || category.presence || DEFAULT_CATEGORY
        Category.find_by(slug: slug) || Category.find_by(name: value.to_s.strip) ||
          Category.find_by(slug: category) || Category.find_by!(slug: DEFAULT_CATEGORY)
      end

      # "Rascunho" in the form always wins. "Publicado" publishes unless the
      # file itself says it's a draft.
      def status_for(meta)
        return "draft" if status == "draft"
        return "draft" if meta["draft"] == true || meta["status"].to_s == "draft"

        "published"
      end

      def date_for(value)
        case value
        when Time, DateTime then value.in_time_zone
        when Date then value.in_time_zone.change(hour: 9)
        when String then Time.zone.parse(english_months(value))
        end
      rescue Date::Error
        nil
      end

      # "12 de março de 2025" -> "12 March 2025", so Notion exports in Portuguese parse.
      def english_months(text)
        text.downcase.gsub(/\bde\b/, " ").gsub(/#{PT_MONTHS.keys.join("|")}/) { |month| PT_MONTHS[month] }.squish
      end

      def tags_for(value)
        list = value.is_a?(Array) ? value : value.to_s.split(",")
        list.map(&:to_s).map(&:strip).compact_blank.join(", ").presence
      end

      def warnings_for(body)
        images = body.scan(LOCAL_IMAGE).flatten.uniq
        images.any? ? [ "imagens locais não importadas: #{images.join(", ")}" ] : []
      end
  end
end
