# frozen_string_literal: true

# A report that an AI client sends with the send_feedback MCP tool: a tool
# that failed, gave wrong data, was confusing, or is missing. Each report
# becomes an issue in a private GitHub repository (McpTools::FeedbackIssueJob).
# A report with the fingerprint of an earlier one adds a comment to its issue.
class CreateMcpFeedbacks < ActiveRecord::Migration[8.1]
  def change
    create_table :mcp_feedbacks do |t|
      t.references :user, foreign_key: { on_delete: :nullify }
      t.references :oauth_application, foreign_key: { on_delete: :nullify }
      t.string :kind, null: false
      t.string :tool_name
      t.text :description, null: false
      t.text :intent
      t.string :fingerprint, null: false
      t.integer :github_issue_number
      t.string :github_issue_url
      t.timestamps
    end
    add_index :mcp_feedbacks, :created_at
    add_index :mcp_feedbacks, :fingerprint
  end
end
