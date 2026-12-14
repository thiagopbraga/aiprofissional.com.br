module Search
  # One row of the FTS5 index per published post.
  class Entry < ApplicationRecord
    self.primary_key = nil

    Result = Data.define(:post_id, :path, :title, :snippet, :published_at)

    MAX_RESULTS = 30

    # Weights for bm25: title matters most, then tags, excerpt and body.
    RANK = "bm25(search_entries, 0, 0, 0, 10.0, 4.0, 1.0, 6.0)"

    class << self
      def index(post)
        transaction do
          where(post_id: post.id).delete_all
          insert_sql = <<~SQL
            INSERT INTO search_entries (post_id, path, published_at, title, excerpt, body, tags)
            VALUES (?, ?, ?, ?, ?, ?, ?)
          SQL
          connection.execute(sanitize_sql_array([ insert_sql,
            post.id, post.path, post.published_at&.iso8601, post.title, post.excerpt.to_s, post.body_text, post.tag_names.join(" ") ]))
        end
      end

      def remove(post_id)
        where(post_id: post_id).delete_all
      end

      def search(query)
        match = match_expression(query)
        return [] if match.blank?

        select("post_id, path, title, published_at, snippet(search_entries, -1, '<mark>', '</mark>', '…', 24) AS snippet")
          .where("search_entries MATCH ?", match)
          .order(Arel.sql(RANK))
          .limit(MAX_RESULTS)
          .map { |row| Result.new(post_id: row.post_id.to_i, path: row.path, title: row.title, snippet: row.snippet, published_at: row.published_at) }
      end

      private
        # Turns free text into a safe FTS5 query: every word is quoted (so
        # characters like - or : never break the syntax) and prefix-matched.
        def match_expression(query)
          query.to_s.scan(/[[:alnum:]]+/).first(10).map { |word| %("#{word}"*) }.join(" ")
        end
    end
  end
end
