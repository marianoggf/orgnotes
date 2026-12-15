# One class per tool. Each has its definition for the API and `call(input)`, which returns what Claude reads
# back, or raises Error with a message telling Claude what went wrong.
module Assistant::Tools
  class Error < StandardError; end

  # The ones that change the card form, and its question; only a draft's conversation has them.
  FORM = %w[ SetTitle SetKind AddBlock AddPicture AttachFile ReplaceBlock RemoveBlock Ask ].freeze
  # The tools that change the card, by name, and the one that writes a reorganization's list of changes.
  CHANGING = %w[ set_title set_kind add_block add_picture attach_file replace_block remove_block propose_reorganization ].freeze
  # What it may read, everywhere.
  READ = %w[ ReadOrganization RequestFile ].freeze
  # What only the widget has: it changes nothing, but can offer a card to put what the user told on, or a proposal to
  # tidy up the cards, while the proposals are on (decision 125).
  WIDGET = %w[ OfferCard OfferReorganization ].freeze
  # On a reorganization's page (MAR-7): its list of changes, and a question when what's asked isn't clear.
  REORGANIZATION = %w[ ProposeReorganization Ask ].freeze

  # Anthropic runs these searches itself and hands back the results with their sources.
  WEB_SEARCH = {
    type: "web_search_20260209", name: "web_search", max_uses: 5,
    user_location: { type: "approximate", country: "AR", timezone: "America/Argentina/Buenos_Aires" }
  }.freeze

  # The content a block takes from the assistant, by its type.
  CONTENT = {
    text: { type: "string", description: "For a text block: the paragraph." },
    items: { type: "array", items: { type: "string" }, description: "For a list or a link block: one string per bullet or per link." },
    todos: {
      type: "array", description: "For a todo block: the tasks, in order.",
      items: { type: "object", properties: { text: { type: "string" }, done: { type: "boolean" } }, required: %w[ text done ], additionalProperties: false }
    },
    rows: {
      type: "array",
      description: 'For a people block (first = the name, second = the role or contact), an event block (first = the date, like "15 ene 2027"; ' \
        "second = what happened or is due), a number block (first = the figure with its unit, like \"$36 M\"; second = what it measures) " \
        "and a place block (first = an address or coordinates; second = what it is).",
      items: { type: "object", properties: { first: { type: "string" }, second: { type: "string" } }, required: %w[ first second ], additionalProperties: false }
    }
  }.freeze

  # The types it can write: everything but pictures, videos, audios and documents, which are files (a picture from the web
  # goes in with add_picture, a file the user attached with attach_file).
  WRITABLE = %w[ text list todo people event link number place ].freeze

  def self.for(conversation)
    names = if conversation.on_reorganization? then REORGANIZATION
    elsif conversation.on_form? then READ + FORM
    else READ + (Setting.proposals? ? WIDGET : WIDGET - %w[ OfferReorganization ])
    end
    names.map { |name| const_get(name).new(conversation) }
  end
end
