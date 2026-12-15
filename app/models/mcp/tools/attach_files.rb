# The last step to put files on a card (decision 123): the files Claude sent to request_file_upload's links become
# parts at the card's end, as the form makes them (Block.create_from_blobs), all in one version of the card, so it's
# undone in the app. Only the user's own uploads for that card, and only once every one of them arrived.
class MCP::Tools::AttachFiles < MCP::Tool
  def definition
    {
      name: name, title: I18n.t("mcp.tools.#{name}"),
      description: "The last step to put files on a card, after request_file_upload and after sending each file to its link: " \
        "puts them at the card's end in the order given, each picture, video and audio as its own block and the documents " \
        "together in one, where the first of them comes, all of them or none. It's one version in the card's history, which can be undone in Affari Ferrari. To put them " \
        "somewhere else on the card, move their blocks with edit_card afterwards. Returns the card as it ends up.",
      inputSchema: {
        type: "object", additionalProperties: false, required: %w[ card_id upload_ids ],
        properties: {
          card_id: { type: "integer" },
          upload_ids: { type: "array", minItems: 1, items: { type: "integer" }, description: "From request_file_upload, in the order to show them." }
        }
      },
      annotations: { readOnlyHint: false, destructiveHint: false, idempotentHint: false, openWorldHint: false },
      _meta: MCP::CardView.tool_meta
    }
  end

  def call(arguments)
    topic = card(arguments["card_id"])
    ids = Array(arguments["upload_ids"]).uniq
    raise MCP::Tools::Error, "Give the upload_ids from request_file_upload." if ids.empty?

    blobs = ids.map do |id|
      MCP::Upload.find(id, user: @user, topic: topic) ||
        raise(MCP::Tools::Error, "There's no upload #{id} waiting for this card: it's for another card, or it's already on one. Nothing was added.")
    end
    waiting = blobs.reject { |blob| MCP::Upload.arrived?(blob) }
    if waiting.any?
      raise MCP::Tools::Error, "No file has arrived for #{waiting.map { |blob| "upload #{blob.id} (\"#{blob.filename}\")" }.join(", ")}: " \
        "send it to its link first, and check the command answered \"Uploaded\". Nothing was added."
    end

    topic.revise { Block.create_from_blobs(topic, blobs) }
    done = "Added #{blobs.map { |blob| "\"#{blob.filename}\"" }.join(", ")} to \"#{topic.title}\", as a new version in its history."
    with_view("#{done} #{standing(topic)}\n#{reply(topic, "actualizada")}\n#{card_json(topic.reload).to_json}", topic)
  end
end
