# The connector's tools, one class per tool (MCP::Tool): four to read, one to show the cards related to what the user
# wants to note down, one to create a card, one to change it, two to put files on it (MCP::Upload), and two only the card's view calls, to open a card from
# that list and to publish it (MCP::CardView).
module MCP::Tools
  # What a tool says went wrong, for Claude to fix and try again.
  class Error < StandardError; end

  ALL = %w[ ListOrganizations ReadOrganization SearchCards ReadCard ShowCards CreateCard EditCard RequestFileUpload AttachFiles OpenCard PublishCard ].freeze

  def self.for(user, base_url)
    ALL.map { |name| const_get(name).new(user, base_url) }
  end
end
