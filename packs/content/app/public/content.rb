# Content module. Public API: Content::Api. Events published:
#   content.post_published  { post_id:, slug: }  a post became public (scheduled posts: when their date arrives)
#   content.post_updated    { post_id:, slug: }  a public post changed
#   content.post_removed    { post_id:, slug: }  a post was unpublished, moved to a future date or deleted
module Content
  def self.table_name_prefix = "content_"

  # Routes, params and partials use "post", not "content_post".
  def self.use_relative_model_naming? = true
end
