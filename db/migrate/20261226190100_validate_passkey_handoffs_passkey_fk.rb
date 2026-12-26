# frozen_string_literal: true

class ValidatePasskeyHandoffsPasskeyFk < ActiveRecord::Migration[8.1]
  def change
    validate_foreign_key :passkey_handoffs, :passkeys
  end
end
