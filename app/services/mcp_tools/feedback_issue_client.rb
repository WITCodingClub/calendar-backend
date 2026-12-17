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

    # The repository is public, or the value is not owner/name. Reports can
    # hold student details, so the job sends nothing to such a repository.
    class NotPrivateError < StandardError; end

    # The issue of a comment is gone (deleted, transferred) or locked.
    class IssueGoneError < Error; end

    REPO_FORMAT = %r{\A[\w.-]+/[\w.-]+\z}

    Issue = Data.define(:number, :url)

    def self.configured? = token.present? && repo.present?

    def self.token
      ENV["MCP_FEEDBACK_GITHUB_TOKEN"].presence || Rails.application.credentials.dig(:mcp_feedback, :github_token).presence
    end

    def self.repo
      ENV["MCP_FEEDBACK_GITHUB_REPO"].presence || Rails.application.credentials.dig(:mcp_feedback, :github_repo).presence
    end

    # Raises NotPrivateError unless GitHub says the repository is private.
    # The answer is kept for the life of the client, one job run.
    def check_private!
      return if @private

      repo = self.class.repo
      raise NotPrivateError, "#{repo.inspect} is not an owner/name repository" unless REPO_FORMAT.match?(repo.to_s)

      response = connection.get("repos/#{repo}")
      raise Error, "GET repo: HTTP #{response.status}" unless response.success?
      raise NotPrivateError, "#{repo} is not private" unless response.body.is_a?(Hash) && response.body["private"] == true

      @private = true
    rescue Faraday::Error => e
      raise Error, "GET repo: #{e.message}"
    end

    # Opens one issue and returns its number and web URL. Raises Error when
    # GitHub does not answer 201.
    def create_issue(title:, body:, labels: [])
      check_private!
      response = connection.post("repos/#{self.class.repo}/issues", { title: title, body: body, labels: labels })
      raise Error, "POST issues: HTTP #{response.status}" unless response.status == 201

      Issue.new(number: response.body.fetch("number"), url: response.body.fetch("html_url"))
    rescue Faraday::Error => e
      raise Error, "POST issues: #{e.message}"
    end

    # Adds a comment to an issue. Raises IssueGoneError when the issue is
    # gone or locked (gone?), and Error for any other answer that is not 201.
    def create_comment(number, body:)
      check_private!
      response = connection.post("repos/#{self.class.repo}/issues/#{number}/comments", { body: body })
      raise IssueGoneError, "POST comments: HTTP #{response.status}" if gone?(response)
      raise Error, "POST comments: HTTP #{response.status}" unless response.status == 201

      response.body.fetch("html_url")
    rescue Faraday::Error => e
      raise Error, "POST comments: #{e.message}"
    end

    private

    # 404 and 410: the issue is deleted or transferred. A 403 means gone only
    # for a locked issue; a rate limit also answers 403, and that one retries.
    def gone?(response)
      return true if [ 404, 410 ].include?(response.status)

      response.status == 403 && response.body.is_a?(Hash) && response.body["message"].to_s.match?(/locked/i)
    end

    # A POST is not sent again by the connection: the job retries. A timeout
    # after GitHub made the issue can still give a second issue on the retry.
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
