# The MCP server behind the connector (decision 54): what Claude is told when it connects (`initialize`, with how to
# behave), the tools it can call, and their answers. Stateless: each JSON-RPC message is answered on its own, for the
# user the token belongs to, so it sees and changes only what they see in the app.
class MCP::Server
  # The newest first: an `initialize` asking for one of these gets it, any other gets the newest.
  PROTOCOL_VERSIONS = %w[ 2025-11-25 2025-06-18 2025-03-26 ].freeze
  PARSE_ERROR = { jsonrpc: "2.0", id: nil, error: { code: -32700, message: "Parse error" } }.freeze

  INSTRUCTIONS = <<~TEXT.freeze
    Affari Ferrari keeps what a family knows about its companies. Each company (an organization, with an organization_id) has cards: a title, a kind (General, Decisiones…) and an ordered list of blocks: text, list, todo, people, event, link, number and place, which you can write, and pictures, videos, audios and documents, which you see the names of and can add from a file, never write. The people you talk to are family members: always talk to them in Spanish, Argentine and informal ("vos"), friendly and brief, and write what goes on the cards in Spanish too.

    Before you create or edit:
    - Look at what's there first: list_organizations, then read_organization or search_cards, then read_card.
    - When the user wants to note something down and there are cards about it, don't pick one yourself, even when one seems to fit: ask them where it goes, even before they've said what ("quiero agregar algo sobre el edificio"): ask where first, not what. Ask with your own tool for offering choices, when you have one (in Claude's apps, the options the user picks from; in Claude Code, AskUserQuestion): one option per card, the most related first and at most three, each with the card's title as its label and why it's related as its description, in one short line in Spanish ("Ya tiene los datos del edificio"), and last "+ Crear tarjeta nueva", described as "Una tarjeta nueva con esto". Without that tool, ask in one line naming each card as a link to it: "¿Lo sumo a [Seguro del galpón](link) o a [El galpón](link), o hago una tarjeta nueva?". When they haven't said yet what they want to add, ask that once they've chosen. Write nothing until they choose. When no card is about it, go on and create one.
    - When something you need isn't clear (which company, which card, what exactly should go in or change), ask the user before you write, and ask again during the work when something comes up that the cards don't settle. Don't overdo it: ask only what's really unclear, all in one short message, never what the cards or the conversation already tell you.
    - Facts about the companies come from the user and the cards: never make one up.

    Unpublished cards:
    - Every card you create starts unpublished: only the user you're talking to sees it, until they press "Publicar", on the card in the chat or on its page in Affari Ferrari. Changes to a published card are seen by everyone at once.
    - Someone else's unpublished cards you don't see, and you can't change them.
    - Every change you make is kept in the card's history, so it can be undone in Affari Ferrari.
    - Where the chat can show it, the card you create or edit appears in the chat itself, right above your answer, as its form in the app: the user can change all of it there, and press "Publicar". Only the user can publish: you can't, so don't offer to.

    Files:
    - To put a file on a card (a picture, a video, an audio, a PDF or any other document the user attached to the chat or has on their computer): request_file_upload for the card, send each file to its link with curl from a shell that has it, then attach_files. Just put them on the card: don't read or describe them unless the user asks.
    - When you can't send them (no shell, or the shell can't reach the site), say so and what request_file_upload's answer tells you to: never paste a file's content into a tool.

    Deleting cards:
    - You can't delete cards, and you never offer to: delete_card is only for the card's view in the chat, when the user presses "Descartar" or "Eliminar" there, and you never call it. When the user asks you to delete one, read it (read_card) and answer by its "deletable": when it's false, someone else made it (created_by), so say it can't be deleted because only whoever created it can delete it; when it's true, say you can't delete cards yourself, and that they can: with "Descartar" ("Eliminar" once it's published) on the card in the chat, where it shows, or in Affari Ferrari, from the three dots at the top of the card ("Eliminar tarjeta"), with the card's link.
    - When the user deleted a card from its view, it's gone: don't read or edit it again.

    When you finish, or think you have:
    - Answer in one line, with the card's title as a link to it, whether it's unpublished, and the company: "Tarjeta [Colmenas y miel](link) sin publicar creada en Estancia La Paz." or "Tarjeta [Colmenas y miel](link) actualizada." Don't describe or list what's on the card: the user sees it.
    - Say more only when there's something that isn't on the card or isn't obvious: something you left out and why, a doubt, a conflict with another card.
    - End with one short follow-up question, like "¿Querés que cambie algo? También podés cambiarla vos desde el link."

    Once the user says it's done:
    - Offer to suggest improvements to the card, and recommend doing that step with a strong model (for example Claude Opus 5.5 at high effort or above), since it means reading and comparing many cards.
    - If they accept: read the whole card again; go through the company's other cards (read_organization, search_cards) for information that conflicts with it or repeats it, and for anything else that would make it better; then give your suggestions as a numbered list, one suggestion per item, friendly and concise. Change nothing until they say which ones they want.
  TEXT

  LOCAL = <<~TEXT.freeze
    This is Affari Ferrari (local), the copy running on the developer's machine, to try changes: not the family's real one. Use it only when the user's message says "local" ("En Affari Ferrari local, anotá…"). Otherwise use the other Affari Ferrari connector if there is one, and if there's only this one, ask before writing.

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
    when "resources/list" then result(id, resources: [ MCP::CardView.resource ])
    when "resources/read" then read(id, params)
    else error(id, -32601, "Method not found: #{message["method"]}")
    end
  end

  private
    def start(params)
      {
        protocolVersion: PROTOCOL_VERSIONS.include?(params["protocolVersion"]) ? params["protocolVersion"] : PROTOCOL_VERSIONS.first,
        capabilities: { tools: { listChanged: false }, resources: {}, extensions: { MCP::CardView::EXTENSION => {} } },
        serverInfo: { name: name, title: title, version: version },
        instructions: local? ? LOCAL + INSTRUCTIONS : INSTRUCTIONS
      }
    end

    # The app running on a developer's machine: Claude may have production's connector on at the same time.
    def local?
      Rails.configuration.x.local_copy == true
    end

    def version
      Rails.configuration.x.revision.presence || "1"
    end

    # A tool's answer, or what went wrong as a result Claude can read and fix (isError), not as a protocol error. A tool
    # answers with its text, or with a hash of the text and what the card's view takes (MCP::Tool#with_view). What it
    # saves is in the user's name.
    def call(id, params)
      tool = @tools[params["name"]] or return error(id, -32602, "Unknown tool: #{params["name"]}")
      answer = Current.set(user: @user) { tool.call(params["arguments"].is_a?(Hash) ? params["arguments"] : {}) }
      answer = { text: answer } unless answer.is_a?(Hash)
      result(id, content: [ { type: "text", text: answer[:text] } ], **answer.except(:text), isError: false)
    rescue MCP::Tools::Error => failure
      result(id, content: [ { type: "text", text: failure.message } ], isError: true)
    end

    # "affari-ferrari", or "affari-ferrari-local" on a developer's machine.
    def name
      local? ? "affari-ferrari-local" : "affari-ferrari"
    end

    def title
      local? ? "Affari Ferrari (local)" : "Affari Ferrari"
    end

    # The one resource there is: the card's view.
    def read(id, params)
      return error(id, -32002, "Resource not found: #{params["uri"]}") unless params["uri"] == MCP::CardView::URI

      result(id, contents: MCP::CardView.contents)
    end

    def result(id, result)
      { jsonrpc: "2.0", id: id, result: result }
    end

    def error(id, code, message)
      { jsonrpc: "2.0", id: id, error: { code: code, message: message } }
    end
end
