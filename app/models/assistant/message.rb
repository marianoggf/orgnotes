# One message in a conversation with Claude. `content` is what goes to the API, as it went or came back; `text`
# is what its bubble shows (nil for the tool results the user never sees). A notice is a bubble from the app
# itself (an error, a refusal) and never goes to Claude; so is a stop, the user interrupting a run. A message dropped from a failed run stays on screen but
# no longer goes to Claude.
class Assistant::Message < ApplicationRecord
  ROLES = %w[ user assistant notice stop ].freeze

  belongs_to :conversation, class_name: "Assistant::Conversation"
  # A file the user uploaded when Claude asked for one. It goes to Claude from here, not from the content.
  has_one_attached :file

  # The tools that ask the user something: the run stops on them until the answer comes.
  QUESTIONS = %w[ ask request_file ].freeze

  validates :role, inclusion: { in: ROLES }

  scope :for_claude, -> { where(dropped: false, role: %w[ user assistant ]) }
  scope :shown, -> { where.not(text: nil) }

  def from_user?
    role == "user"
  end

  # The question it asks the user: an ask, or a request_file call for a file.
  def question
    content.find { |block| block["type"] == "tool_use" && QUESTIONS.include?(block["name"]) } if role == "assistant"
  end

  def file_request
    question if question&.dig("name") == "request_file"
  end

  # What a feedback keeps of it (Assistant::Feedback): files stay out, marked where they were.
  def to_transcript
    { "role" => role, "text" => text, "content" => content, "dropped" => dropped, "api_call" => api_call, "at" => created_at.iso8601 }
  end

  def to_api
    { role: role, content: content.map { |block| with_file(block) } }.deep_symbolize_keys
  end

  private
    # Files are kept as attachments, and put back into the content as base64 when it's sent.
    def with_file(block)
      if block["attached"]
        { "type" => block["type"], "source" => { "type" => "base64", "media_type" => file.content_type, "data" => Base64.strict_encode64(file.download) } }
      elsif block["type"] == "tool_result" && block["content"].is_a?(Array)
        block.merge("content" => block["content"].map { |inner| with_file(inner) })
      else
        block
      end
    end
end
