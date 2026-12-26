# frozen_string_literal: true

# A sign-in handoff names the passkey that opened it, so the session that it
# becomes can be revoked with the passkey. Removing the passkey removes its
# unspent handoffs. The foreign key is validated in the next migration.
#
# The steps do not share a transaction, because the index builds concurrently.
# Each step can run again, so a failure halfway does not block later deploys. A
# concurrent build that fails leaves an INVALID index, which goes first.
class AddPasskeyToPasskeyHandoffs < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  INDEX = "index_passkey_handoffs_on_passkey_id"

  def up
    add_column :passkey_handoffs, :passkey_id, :bigint, if_not_exists: true
    remove_index :passkey_handoffs, name: INDEX, algorithm: :concurrently if invalid_index?
    add_index :passkey_handoffs, :passkey_id, name: INDEX, algorithm: :concurrently, if_not_exists: true
    add_foreign_key :passkey_handoffs, :passkeys, on_delete: :cascade, validate: false, if_not_exists: true
  end

  def down
    remove_foreign_key :passkey_handoffs, :passkeys, if_exists: true
    remove_column :passkey_handoffs, :passkey_id, if_exists: true
  end

  private

  def invalid_index?
    select_value(<<~SQL.squish)
      SELECT 1 FROM pg_index
      JOIN pg_class ON pg_class.oid = pg_index.indexrelid
      WHERE pg_class.relname = #{quote(INDEX)} AND NOT pg_index.indisvalid
    SQL
  end
end
