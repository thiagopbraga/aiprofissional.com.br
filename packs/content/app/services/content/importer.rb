require "yaml"

module Content
  # Imports Markdown files as posts. Understands the formats Thiago's content
  # comes in:
  #
  # * Front matter (Jekyll/Hugo/Astro, i.e. the personal site): title, date,
  #   slug, category/categories, tags, description/excerpt/summary, draft/status,
  #   source_title, source_author, source_url.
  # * Notion export: no front matter, title in the first "# " heading or in the
  #   file name ("My page 1a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d.md"), plus
  #   "Property: value" lines right after the title (Tags, Category, Created).
  # * Google Docs "Download > Markdown": no front matter, title in the first heading.
  #
  # Posts are created as drafts unless told otherwise, so every import can be
  # reviewed in the admin before publishing. Existing slugs are skipped unless
  # update: true.
  class Importer
    Result = Data.define(:file, :action, :slug, :title, :message, :warnings)

    NOTION_ID = /\s+[0-9a-f]{32}\z/i
    NOTION_PROPERTY = /\A(Tags|Category|Categoria|Created|Date|Data|Status|Source|Fonte|URL|Author|Autor):\s*(.+)\z/i
    LOCAL_IMAGE = /!\[[^\]]*\]\((?!https?:\/\/)([^)\s]+)/

    def initialize(category: "artigos", status: "draft", update: false, dry_run: false)
      @default_category = category
      @default_status = status
      @update = update
      @dry_run = dry_run
    end

    # files: paths or objects responding to #original_filename and #read (uploads)
    def import(files)
      Array(files).map { |file| import_one(file) }
    end

    private
      def import_one(file)
        name, raw = read(file)
        attributes, warnings = parse(name, raw)
        post = Post.find_or_initialize_by(slug: attributes[:slug].presence || attributes[:title].to_s.parameterize)

        if post.persisted? && !@update
          return Result.new(file: name, action: :skipped, slug: post.slug, title: post.title, message: "já existe", warnings: warnings)
        end

        action = post.persisted? ? :updated : :created
        post.assign_attributes(attributes.except(:slug, :tag_list))
        post.tag_list = attributes[:tag_list] if attributes[:tag_list]

        if @dry_run
          return Result.new(file: name, action: post.valid? ? action : :invalid, slug: post.slug, title: post.title,
            message: post.errors.full_messages.to_sentence.presence, warnings: warnings)
        end

        if post.save
          Result.new(file: name, action: action, slug: post.slug, title: post.title, message: nil, warnings: warnings)
        else
          Result.new(file: name, action: :invalid, slug: post.slug, title: post.title, message: post.errors.full_messages.to_sentence, warnings: warnings)
        end
      rescue Psych::Exception, ArgumentError => error
        Result.new(file: name, action: :invalid, slug: nil, title: nil, message: error.message, warnings: [])
      end

      def read(file)
        if file.respond_to?(:original_filename)
          [ file.original_filename, file.read.force_encoding("UTF-8") ]
        else
          [ File.basename(file.to_s), File.read(file, encoding: "UTF-8") ]
        end
      end

      def parse(name, raw)
        front_matter, body = split_front_matter(raw.delete_prefix("﻿").gsub("\r\n", "\n"))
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
          published_at: date_for(meta["date"] || meta["published_at"] || meta["created"]),
          source_title: meta["source_title"].presence,
          source_author: (meta["source_author"] || meta["author"] || meta["autor"]).presence,
          source_url: (meta["source_url"] || meta["source"] || meta["fonte"] || meta["url"]).presence,
          tag_list: tags_for(meta["tags"])
        }

        [ attributes, warnings_for(body) ]
      end

      def split_front_matter(text)
        match = text.match(/\A---\s*\n(.*?)\n---\s*\n?(.*)\z/m)
        return [ {}, text ] unless match

        data = YAML.safe_load(match[1], permitted_classes: [ Date, Time ]) || {}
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
          key = { "categoria" => "category", "data" => "date", "fonte" => "source" }.fetch(match[1].downcase, match[1].downcase)
          properties[key] = match[2].strip
          lines.shift
        end
        [ properties, lines.join ]
      end

      def category_for(value)
        slug = value.to_s.parameterize.presence || @default_category
        Category.find_by(slug: slug) || Category.find_by(name: value.to_s.strip) || Category.find_by!(slug: @default_category)
      end

      def status_for(meta)
        return "draft" if meta["draft"] == true
        return meta["status"] if Post.statuses.key?(meta["status"].to_s)

        @default_status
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

      PT_MONTHS = %w[janeiro fevereiro março abril maio junho julho agosto setembro outubro novembro dezembro]
        .zip(Date::MONTHNAMES.compact).to_h

      # "12 de março de 2025" -> "12 March 2025", so Notion exports in Portuguese parse.
      def english_months(text)
        text.to_s.dup.force_encoding(Encoding::UTF_8).downcase.gsub(/\bde\b/, " ").gsub(/#{PT_MONTHS.keys.join("|")}/) { |month| PT_MONTHS[month] }.squish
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
