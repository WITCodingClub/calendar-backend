# frozen_string_literal: true

# A display token gives an e-paper display, such as a TRMNL device, read
# access to one person's class day at GET /display/today (docs/display-feed.md).
#
# Only a digest of the token is stored, like a meeting link, so a database
# read does not give anyone a working token. last4 lets the person tell their
# tokens apart.
class CreateDisplayTokens < ActiveRecord::Migration[8.1]
  def change
    create_table :display_tokens do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.string :name, null: false
      t.string :token_digest, null: false
      t.string :last4, null: false
      t.datetime :last_used_at
      t.datetime :revoked_at
      t.timestamps
    end
    add_index :display_tokens, :token_digest, unique: true
  end
end
