# Puts a file the user attached in the field on the card, in the part of its kind: a picture, a video, an audio
# (with what it says under it, when it was transcribed) or, for anything else, a document. The block keeps the
# message's own file, which stays until neither of them has it.
class Assistant::Tools::AttachFile
  def initialize(conversation)
    @conversation = conversation
  end

  def definition
    {
      name: "attach_file",
      description: "Put a file the user attached to one of their messages on the card: a picture as a picture block, a video as a " \
        "video block, an audio as an audio block (its transcript shows under it), anything else as a document block. Call it when " \
        "they ask for the file to be on the card, or when they send files with no instruction. Don't call it for a file they only " \
        "want you to read.",
      input_schema: {
        type: "object", additionalProperties: false, required: %w[ name ],
        properties: {
          name: { type: "string", description: "The file's name, as it came: Attached file \"…\"." },
          caption: { type: "string", description: "For a picture: what it shows, short and in Spanish, when it helps. Leave it out otherwise." },
          before: { type: "string", description: "The id of the block to put it before. Leave it out to add it at the end." }
        }
      }
    }
  end

  def call(input)
    draft = @conversation.draft
    before = @conversation.block(input["before"]) if input["before"].present?
    blob = attached(input["name"].to_s.strip)

    block = if blob.image?
      draft.blocks.create!(type: "Block::Picture", content: [ [ blob.id, input["caption"].to_s.strip ] ], files: [ blob ])
    elsif blob.video?
      draft.blocks.create!(type: "Block::Video", content: [ [ blob.id, "" ] ], files: [ blob ])
    elsif blob.audio?
      draft.blocks.create!(type: "Block::Audio", content: [ [ blob.id, blob.filename.to_s ] ], files: [ blob ])
    else
      draft.blocks.create!(type: "Block::Document", content: [ [ blob.id, blob.filename.base ] ], files: [ blob ])
    end
    block.move_to(before.position) if before
    @conversation.show_block(block, before: before, added: true)
    "Added. Its id is #{block.id}."
  end

  private
    # The file with that name among what the user attached, the latest when two have it.
    def attached(name)
      blobs = @conversation.messages.for_claude.where(role: "user").with_attached_files.reverse.flat_map { |message| message.files.blobs }
      blobs.find { |blob| blob.filename.to_s == name } ||
        raise(Assistant::Tools::Error, "No file called \"#{name}\" was attached. Attached: #{blobs.map { |blob| blob.filename.to_s }.uniq.join(", ").presence || "none"}.")
    end
end
