require "test_helper"

class Assistant::FeedbackTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    @draft = topics(:new_draft)
    @conversation = assistant_conversations(:on_draft)
  end

  test "a thumb keeps a copy of the conversation, Claude's instructions, the card and the revision" do
    @draft.blocks.create!(type: "Block::Text", content: "Hola")
    instruction = @conversation.ask("Agregá una foto de San Martín")
    @conversation.messages.create!(role: "assistant", content: [ { type: "text", text: "Listo." } ], text: "Listo.",
      api_call: { id: "msg_1", model: "claude-opus-5-5", stop_reason: "end_turn", seconds: 2.1 })

    feedback = Assistant::Feedback.give(@draft, user: users(:mariano), vote: "down", comment: "  Puso un link  ")

    assert_equal [ "down", "Puso un link", @conversation ], [ feedback.vote, feedback.comment, feedback.conversation ]
    assert_equal [ "user", "assistant" ], feedback.transcript.map { |message| message["role"] }
    assert_equal instruction.text, feedback.transcript.first["text"]
    assert_equal "msg_1", feedback.transcript.last.dig("api_call", "id")
    assert_equal Assistant::Conversation::MODEL, feedback.instructions["model"]
    assert_match "You help the user fill in a card", feedback.instructions["system"]
    assert_includes feedback.instructions["tools"].map { |tool| tool["name"] }, "add_picture"
    assert_equal "Hola", feedback.card.dig("blocks", 0, "text")
    assert_equal Assistant::Feedback::REVISION, feedback.revision
  end

  test "it keeps what it can when the user never talked to the assistant, and an empty comment is none" do
    @conversation.destroy

    feedback = Assistant::Feedback.give(@draft, user: users(:mariano), vote: "up", comment: "  ")

    assert_nil feedback.conversation
    assert_nil feedback.comment
    assert_equal [ [], {} ], [ feedback.transcript, feedback.instructions ]
  end

  test "only a thumb down becomes an issue, filed once" do
    assert_enqueued_with(job: Assistant::FeedbackIssueJob) { Assistant::Feedback.give(@draft, user: users(:mariano), vote: "down", comment: "") }
    assert_no_enqueued_jobs(only: Assistant::FeedbackIssueJob) { Assistant::Feedback.give(@draft, user: users(:mariano), vote: "up", comment: "") }

    feedback = Assistant::Feedback.last
    feedback.update!(issue_url: "https://github.com/marianoggf/orgnotes/issues/1")
    assert_no_changes(-> { feedback.reload.issue_url }) { feedback.file_issue }
  end

  test "a vote is up or down" do
    assert_raises(ActiveRecord::RecordInvalid) { Assistant::Feedback.give(@draft, user: users(:mariano), vote: "meh", comment: "") }
  end
end
