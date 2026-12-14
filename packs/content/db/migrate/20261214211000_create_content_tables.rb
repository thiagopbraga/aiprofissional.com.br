class CreateContentTables < ActiveRecord::Migration[8.1]
  def change
    create_table :content_categories do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.text :description
      t.integer :position, null: false, default: 0

      t.timestamps
    end
    add_index :content_categories, :slug, unique: true
    add_index :content_categories, :name, unique: true

    create_table :content_posts do |t|
      t.references :category, null: false, foreign_key: { to_table: :content_categories }
      t.string :title, null: false
      t.string :slug, null: false
      t.string :excerpt
      t.text :body, null: false
      t.string :status, null: false, default: "draft"
      t.datetime :published_at
      t.string :source_title
      t.string :source_author
      t.string :source_url

      t.timestamps
    end
    add_index :content_posts, :slug, unique: true
    add_index :content_posts, [ :status, :published_at ]

    create_table :content_tags do |t|
      t.string :name, null: false
      t.string :slug, null: false

      t.timestamps
    end
    add_index :content_tags, :slug, unique: true

    create_table :content_taggings do |t|
      t.references :post, null: false, foreign_key: { to_table: :content_posts }
      t.references :tag, null: false, foreign_key: { to_table: :content_tags }

      t.timestamps
    end
    add_index :content_taggings, [ :post_id, :tag_id ], unique: true
  end
end
