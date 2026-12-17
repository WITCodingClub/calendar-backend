# frozen_string_literal: true

# One row for each MCP tool call (docs/mcp.md, "Agent feedback"): the tool,
# the result, the time it took, the intent that the AI client gave, and a
# digest of the other arguments, never their values. A row expires after
# McpToolCall::RETENTION, and Cleanup::ExpiredRecordsJob deletes it.
class CreateMcpToolCalls < ActiveRecord::Migration[8.1]
  def change
    create_table :mcp_tool_calls do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.references :oauth_application, foreign_key: { on_delete: :nullify }
      t.string :tool_name, null: false
      t.string :status, null: false
      t.text :intent
      t.string :arguments_digest
      t.integer :duration_ms
      t.datetime :expires_at, null: false
      t.datetime :created_at, null: false
    end
    add_index :mcp_tool_calls, :expires_at
    add_index :mcp_tool_calls, %i[tool_name created_at]
  end
end
