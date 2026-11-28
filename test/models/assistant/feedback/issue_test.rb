require "test_helper"

class Assistant::Feedback::IssueTest < ActiveSupport::TestCase
  setup do
    conversation = assistant_conversations(:on_draft)
    conversation.ask("Agregá una foto de San Martín")
    conversation.messages.create!(role: "assistant", content: [
      { type: "tool_use", id: "t1", name: "add_block", input: { type: "link", items: [ "https://commons.wikimedia.org/wiki/Category:San_Martin" ] } }
    ])
    conversation.messages.create!(role: "user", content: [ { type: "tool_result", tool_use_id: "t1", content: "Added." } ])
    conversation.messages.create!(role: "assistant", content: [ { type: "text", text: "Agregué el enlace." } ], text: "Agregué el enlace.")
    @feedback = Assistant::Feedback.give(topics(:new_draft), user: users(:mariano), vote: "down", comment: "Le pedí una foto y puso un link")
    @issue = Assistant::Feedback::Issue.new(@feedback)
  end

  test "Claude reads the comment and what the user asked, what the assistant did and what it said" do
    story = @issue.story

    assert story.start_with?("Their comment: Le pedí una foto y puso un link")
    assert_match "User: Agregá una foto de San Martín", story
    assert_match %(Assistant called add_block {"type":"link"), story
    assert_match "Assistant: Agregué el enlace.", story
    assert_no_match "<card>", story
  end

  test "Claude drafts it: its type, title, what happened and what it should have done" do
    with_claude_answering(drafted) do |fake|
      draft = @issue.draft
      assert_equal [ "Feature", "Pone un enlace cuando le piden una foto" ], draft.values_at("type", "title")
      assert_equal "Hay un bloque de foto y ningún enlace.", draft["expected"]

      request = fake.requests.first
      assert_equal [ "file_issue" ], request[:tools].map { |tool| tool[:name] }
      assert_equal @issue.story, request[:messages].first[:content]
    end
  end

  test "it files the issue with its type and the AI area label, with the comment, what was asked and what it should have done" do
    sent = nil
    linear = fake_linear { |input| sent = input; "https://linear.app/marianoggf/issue/MAR-30" }

    url = with_claude_answering(drafted) { @issue.create(linear) }

    assert_equal "https://linear.app/marianoggf/issue/MAR-30", url
    assert_equal [ "Pone un enlace cuando le piden una foto", users(:mariano), "Feature" ], sent.values_at(:title, :user, :type)
    assert_equal Rails.configuration.x.feedback_linear[:area_label_id], sent[:area_label_id]
    assert_match "> Le pedí una foto y puso un link", sent[:description]
    assert_match "Qué debería haber hecho (borrador del caso de prueba)**\n\nHay un bloque de foto y ningún enlace.", sent[:description]
    assert_match "> Agregá una foto de San Martín", sent[:description]
    assert_match "Comentario #{@feedback.id} · Aldea S.A.", sent[:description]
  end

  test "without Linear's credentials Claude isn't asked, and when Claude drafts nothing the comment is the title" do
    assert_nil @issue.create(fake_linear(configured: false) { flunk "Linear was called" })

    with_claude_answering(claude_message(:end_turn, { type: "text", text: "No sé." })) do
      assert_equal({ "type" => "Bug", "title" => "👎 Le pedí una foto y puso un link" }, @issue.draft)
    end
  end

  private
    def fake_linear(configured: true, &filed)
      Linear.new.tap do |linear|
        linear.define_singleton_method(:configured?) { configured }
        linear.define_singleton_method(:file) { |**input| filed.call(input) }
      end
    end

    def drafted
      claude_message(:tool_use, { type: "tool_use", id: "d1", name: "file_issue", input: {
        type: "Feature", title: "Pone un enlace cuando le piden una foto",
        what_happened: "Pidió una foto y el asistente agregó un enlace.", expected: "Hay un bloque de foto y ningún enlace."
      } })
    end
end
