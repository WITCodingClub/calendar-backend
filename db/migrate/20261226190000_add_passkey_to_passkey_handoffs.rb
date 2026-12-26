# frozen_string_literal: true

# A sign-in handoff names the passkey that opened it, so the session that it
# becomes can be revoked with the passkey. Removing the passkey removes its
# unspent handoffs. The foreign key is validated in the next migration.
class AddPasskeyToPasskeyHandoffs < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_reference :passkey_handoffs, :passkey, index: { algorithm: :concurrently }
    add_foreign_key :passkey_handoffs, :passkeys, on_delete: :cascade, validate: false
  end
end
