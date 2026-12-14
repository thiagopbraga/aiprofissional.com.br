class CreateNewsletterSubscribers < ActiveRecord::Migration[8.1]
  def change
    create_table :newsletter_subscribers do |t|
      t.string :email_address, null: false
      t.string :status, null: false, default: "pending"
      t.datetime :confirmed_at
      t.datetime :unsubscribed_at

      t.timestamps
    end
    add_index :newsletter_subscribers, :email_address, unique: true
    add_index :newsletter_subscribers, :status
  end
end
