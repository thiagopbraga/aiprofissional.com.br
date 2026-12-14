class CreateSearchEntries < ActiveRecord::Migration[8.1]
  def change
    # remove_diacritics makes "titulo" match "título".
    create_virtual_table :search_entries, :fts5, [
      "post_id UNINDEXED",
      "path UNINDEXED",
      "published_at UNINDEXED",
      "title",
      "excerpt",
      "body",
      "tags",
      "tokenize = 'unicode61 remove_diacritics 2'"
    ]
  end
end
