# The first step to put files on a card (decision 123): a link for each file, for Claude to send the file to from
# a shell (MCP::Upload). Nothing is on the card until attach_files.
class MCP::Tools::RequestFileUpload < MCP::Tool
  MOST = 10

  def definition
    {
      name: name, title: I18n.t("mcp.tools.#{name}"),
      description: "The first step to put files on a card: pictures, videos, PDFs and any other document the user attached to the " \
        "chat or has on their computer. You never write a file's content yourself: this gives you a link for each file, you " \
        "send each file to its link with curl from a shell that has it (your code execution tool or the terminal), and then " \
        "attach_files puts them on the card. Don't read or summarize the files unless the user asks. Read the card first " \
        "(read_card, or create_card for a new one).",
      inputSchema: {
        type: "object", additionalProperties: false, required: %w[ card_id names ],
        properties: {
          card_id: { type: "integer" },
          names: {
            type: "array", minItems: 1, maxItems: MOST, items: { type: "string" },
            description: "Each file's name as the card should show it, with its extension: \"Contrato de alquiler.pdf\". A file " \
              "attached to the chat may be stored with a prefix (\"9d242b39-contrato.pdf\"): leave the prefix out."
          }
        }
      },
      annotations: { readOnlyHint: false, destructiveHint: false, idempotentHint: false, openWorldHint: false }
    }
  end

  def call(arguments)
    topic = card(arguments["card_id"])
    names = Array(arguments["names"]).map { |name| name.to_s.strip }
    raise MCP::Tools::Error, "Give each file's name in \"names\", up to #{MOST} at a time." if names.empty? || names.any?(&:empty?) || names.size > MOST

    uploads = names.map do |name|
      blob = MCP::Upload.start(user: @user, topic: topic, name: name)
      { upload_id: blob.id, name: name, link: @base_url + Rails.application.routes.url_helpers.mcp_upload_path(MCP::Upload.token(blob)) }
    end
    "Nothing is on \"#{topic.title}\" yet. Send each file to its link from a shell that has the file, one command per file, " \
      "with the file's real path (a file attached to the chat is in /mnt/user-data/uploads: list it):\n\n" \
      "curl -sS -T \"/path/to/the/file\" \"<link>\"\n\n" \
      "Each answers \"Uploaded …\" once the file arrived. Then call attach_files with card_id #{topic.id} and the upload_ids. " \
      "Each link takes one file and lasts #{MCP::Upload::LINK_LASTS.inspect}.\n\n" \
      "If you have no shell, or it can't reach the site (a blocked host, a 403 from a proxy), don't try another way. Tell " \
      "the user, in Spanish, that you couldn't send the files from here, and the two ways out: they can add them themselves " \
      "on the card in Affari Ferrari (\"Editar\", then the + and \"Fotos\", \"Videos\" or \"Documentos\"), with its link, " \
      "#{card_url(topic)}; and for you to be able to, they add #{URI(@base_url).host} in Claude's settings, under Capabilities, " \
      "\"Allowed websites\", and ask again in a new chat.\n#{{ uploads: uploads }.to_json}"
  end
end
