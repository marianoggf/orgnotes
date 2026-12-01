# The connector's tools, one class per tool (MCP::Tool): four to read, one to create a card and one to change it.
module MCP::Tools
  # What a tool says went wrong, for Claude to fix and try again.
  class Error < StandardError; end

  ALL = %w[ ListOrganizations ReadOrganization SearchCards ReadCard CreateCard EditCard ].freeze

  def self.for(user, base_url)
    ALL.map { |name| const_get(name).new(user, base_url) }
  end
end
