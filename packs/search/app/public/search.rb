# Search module. Owns /busca and its own FTS5 index, fed by
# content.post_published / post_updated / post_removed.
# Events published:
#   search.performed  { query:, results: }
module Search
  def self.table_name_prefix = "search_"
  def self.use_relative_model_naming? = true
end
