# frozen_string_literal: true

module McpTools
  # Opens issues in the private GitHub repository that collects the reports
  # of the send_feedback tool (docs/mcp.md, "Agent feedback").
  #
  # The token and the repository come from MCP_FEEDBACK_GITHUB_TOKEN and
  # MCP_FEEDBACK_GITHUB_REPO, else from the credentials
  # (mcp_feedback.github_token, mcp_feedback.github_repo). The token needs
  # only "Issues: read and write" on that one repository. Without both, the
  # client is not configured and the reports stay in the database.
  class FeedbackIssueClient
    API_URL = "https://api.github.com"

    class Error < StandardError; end

    Issue = Data.define(:number, :url)

    def self.configured? = token.present? && repo.present?

    def self.token
      ENV["MCP_FEEDBACK_GITHUB_TOKEN"].presence || Rails.application.credentials.dig(:mcp_feedback, :github_token).presence
    end

    def self.repo
      ENV["MCP_FEEDBACK_GITHUB_REPO"].presence || Rails.application.credentials.dig(:mcp_feedback, :github_repo).presence
    end

    # Opens one issue and returns its number and web URL. Raises Error when
    # GitHub does not answer 201.
    def create_issue(title:, body:, labels: [])
      response = connection.post("repos/#{self.class.repo}/issues", { title: title, body: body, labels: labels })
      raise Error, "POST issues: HTTP #{response.status}" unless response.status == 201

      Issue.new(number: response.body.fetch("number"), url: response.body.fetch("html_url"))
    rescue Faraday::Error => e
      raise Error, "POST issues: #{e.message}"
    end

    # Adds a comment to an issue. Raises Error when GitHub does not answer 201.
    def create_comment(number, body:)
      response = connection.post("repos/#{self.class.repo}/issues/#{number}/comments", { body: body })
      raise Error, "POST comments: HTTP #{response.status}" unless response.status == 201

      response.body.fetch("html_url")
    rescue Faraday::Error => e
      raise Error, "POST comments: #{e.message}"
    end

    private

    # A POST is not sent again by the connection: the job retries, and the
    # saved issue number stops a second issue.
    def connection
      @connection ||= HttpFetcher.connection(url: API_URL, retry_methods: []) do |f|
        f.request :json
        f.response :json, content_type: /\bjson$/
        f.headers["Accept"] = "application/vnd.github+json"
        f.headers["X-GitHub-Api-Version"] = "2022-11-28"
        f.headers["Authorization"] = "Bearer #{self.class.token}"
      end
    end
  end
end
