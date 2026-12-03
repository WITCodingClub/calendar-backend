# frozen_string_literal: true

module McpTools
  # The skills of the MCP server: the Skills extension (SEP-2640), see
  # docs/mcp.md, "Skills". Each directory in app/mcp_skills/ is one skill
  # with a SKILL.md. The SDK serves each file as a skill:// resource and
  # lists its SHA-256 digest, so a client can keep an approval until the
  # file changes.
  #
  # The server gives the same skills to every token, as it does with the
  # tools and the prompts, so the cache scope stays public.
  module Skills
    DIRECTORY = Rails.root.join("app/mcp_skills")

    # The SDK reads the files and records their inodes. A file that changes
    # after that answers -32603, so with code reloading on (development),
    # the skills are read again for each request.
    def self.all
      return load_skills if Rails.application.config.enable_reloading

      @all ||= load_skills
    end

    def self.load_skills = MCP::Skill.from_directory(DIRECTORY.to_s)

    # Without code reloading, the skills load at boot
    # (config/initializers/mcp_skills.rb). A skill that the SDK refuses then
    # stops the boot, so a deploy fails before it takes traffic. A lazy load
    # would let the new container start and answer 500 to every MCP request.
    def self.preload! = all
  end
end
