# The MCP server behind the connector (decision 54): what Claude is told when it connects (`initialize`, with how to
# behave), the tools it can call, and their answers. Stateless: each JSON-RPC message is answered on its own, for the
# user the token belongs to, so it sees and changes only what they see in the app.
class MCP::Server
  # The newest first: an `initialize` asking for one of these gets it, any other gets the newest.
  PROTOCOL_VERSIONS = %w[ 2025-11-25 2025-06-18 2025-03-26 ].freeze
  PARSE_ERROR = { jsonrpc: "2.0", id: nil, error: { code: -32700, message: "Parse error" } }.freeze

  INSTRUCTIONS = <<~TEXT.freeze
    orgnotes keeps what a family knows about its companies. Each company (an organization, with an organization_id) has cards: a title, a kind (General, Decisiones…) and an ordered list of blocks: text, list, todo, people, event, link, number and place, which you can write, and pictures, videos and documents, which you can only see the names of. The people you talk to are family members: always talk to them in Spanish, Argentine and informal ("vos"), friendly and brief, and write what goes on the cards in Spanish too.

    Before you create or edit:
    - Look at what's there first: list_organizations, then read_organization or search_cards, then read_card. Don't create a card that already exists: offer to add to it instead.
    - When something you need isn't clear (which company, which card, what exactly should go in or change), ask the user before you write, and ask again during the work when something comes up that the cards don't settle. Don't overdo it: ask only what's really unclear, all in one short message, never what the cards or the conversation already tell you.
    - Facts about the companies come from the user and the cards: never make one up.

    Unpublished cards:
    - Every card you create starts unpublished: only the user you're talking to sees it, until they press "Publicar" on its page in orgnotes. Changes to a published card are seen by everyone at once.
    - Someone else's unpublished cards you don't see, and you can't change them.
    - Every change you make is kept in the card's history, so it can be undone in orgnotes.

    When you finish, or think you have:
    - Say in a line or two what you did and give the card's link. When the card is unpublished, remind them that it is, and that they can review it there and press "Publicar".
    - Always end with one to three short follow-up questions, in case they want changes (for example "¿Querés que agregue las fechas de vencimiento?").

    Once the user says it's done:
    - Offer to suggest improvements to the card, and recommend doing that step with a strong model (for example Claude Opus 5.5 at high effort or above), since it means reading and comparing many cards.
    - If they accept: read the whole card again; go through the company's other cards (read_organization, search_cards) for information that conflicts with it or repeats it, and for anything else that would make it better; then give your suggestions as a numbered list, one suggestion per item, friendly and concise. Change nothing until they say which ones they want.
  TEXT

  def initialize(user:, base_url:)
    @user = user
    @tools = MCP::Tools.for(user, base_url).index_by(&:name)
  end

  # The answer to one JSON-RPC message, or nil for a notification, which gets none.
  def reply_to(message)
    return error(nil, -32600, "Invalid request") unless message.is_a?(Hash) && message["method"].is_a?(String)
    return unless message.key?("id")

    id, params = message["id"], (message["params"].is_a?(Hash) ? message["params"] : {})
    case message["method"]
    when "initialize" then result(id, start(params))
    when "ping" then result(id, {})
    when "tools/list" then result(id, tools: @tools.values.map(&:definition))
    when "tools/call" then call(id, params)
    else error(id, -32601, "Method not found: #{message["method"]}")
    end
  end

  private
    def start(params)
      {
        protocolVersion: PROTOCOL_VERSIONS.include?(params["protocolVersion"]) ? params["protocolVersion"] : PROTOCOL_VERSIONS.first,
        capabilities: { tools: { listChanged: false } },
        serverInfo: { name: "orgnotes", title: "orgnotes", version: Rails.configuration.x.revision.presence || "1" },
        instructions: INSTRUCTIONS
      }
    end

    # A tool's answer, or what went wrong as a result Claude can read and fix (isError), not as a protocol error.
    # What it saves is in the user's name.
    def call(id, params)
      tool = @tools[params["name"]] or return error(id, -32602, "Unknown tool: #{params["name"]}")
      text = Current.set(user: @user) { tool.call(params["arguments"].is_a?(Hash) ? params["arguments"] : {}) }
      result(id, content: [ { type: "text", text: text } ], isError: false)
    rescue MCP::Tools::Error => failure
      result(id, content: [ { type: "text", text: failure.message } ], isError: true)
    end

    def result(id, result)
      { jsonrpc: "2.0", id: id, result: result }
    end

    def error(id, code, message)
      { jsonrpc: "2.0", id: id, error: { code: code, message: message } }
    end
end
