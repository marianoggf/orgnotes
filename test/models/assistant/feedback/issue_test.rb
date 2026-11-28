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

  test "it files the issue in Triage in the user's name, with its type's label and the AI area label, and returns its address" do
    sent = nil
    answer = linear_answer(Net::HTTPOK, { data: { issueCreate: { success: true, issue: { url: "https://linear.app/marianoggf/issue/MAR-30" } } } })
    @issue.define_singleton_method(:credentials) { { client_id: "id", client_secret: "secret" } }
    @issue.define_singleton_method(:deliver) do |input|
      sent = input
      answer
    end

    url = with_claude_answering(drafted) { @issue.create }

    linear = Rails.configuration.x.feedback_linear
    assert_equal "https://linear.app/marianoggf/issue/MAR-30", url
    assert_equal "Pone un enlace cuando le piden una foto", sent[:title]
    assert_equal users(:mariano).name, sent[:createAsUser]
    assert_equal [ linear[:label_ids]["Feature"], linear[:area_label_id] ], sent[:labelIds]
    assert_equal linear.values_at(:team_id, :project_id, :state_id), sent.values_at(:teamId, :projectId, :stateId)
    assert_match "> Le pedí una foto y puso un link", sent[:description]
    assert_match "Qué debería haber hecho (borrador del caso de prueba)**\n\nHay un bloque de foto y ningún enlace.", sent[:description]
    assert_match "> Agregá una foto de San Martín", sent[:description]
    assert_match "Comentario #{@feedback.id} · Aldea S.A.", sent[:description]
  end

  test "without the app's credentials nothing is filed, and when Claude drafts nothing the comment is the title" do
    @issue.define_singleton_method(:credentials) { nil }
    @issue.define_singleton_method(:deliver) { |_input| flunk "Linear was called" }
    assert_nil @issue.create

    with_claude_answering(claude_message(:end_turn, { type: "text", text: "No sé." })) do
      assert_equal({ "type" => "Bug", "title" => "👎 Le pedí una foto y puso un link" }, @issue.draft)
    end
  end

  test "a Linear error fails the job, so it shows, even when it comes with a 200" do
    @issue.define_singleton_method(:credentials) { { client_id: "id", client_secret: "secret" } }

    unauthorized = linear_answer(Net::HTTPUnauthorized, { errors: [ { message: "Authentication required" } ] })
    @issue.define_singleton_method(:deliver) { |_input| unauthorized }
    error = with_claude_answering(drafted) { assert_raises(RuntimeError) { @issue.create } }
    assert_match "Linear answered 401", error.message

    not_created = linear_answer(Net::HTTPOK, { data: nil, errors: [ { message: "Entity not found" } ] })
    @issue.define_singleton_method(:deliver) { |_input| not_created }
    error = with_claude_answering(drafted) { assert_raises(RuntimeError) { @issue.create } }
    assert_match "Entity not found", error.message
  end

  private
    def linear_answer(kind, body)
      code = { Net::HTTPOK => "200", Net::HTTPUnauthorized => "401" }.fetch(kind)
      kind.new("1.1", code, "").tap do |response|
        response.instance_variable_set(:@body, body.to_json)
        response.instance_variable_set(:@read, true)
      end
    end

    def drafted
      claude_message(:tool_use, { type: "tool_use", id: "d1", name: "file_issue", input: {
        type: "Feature", title: "Pone un enlace cuando le piden una foto",
        what_happened: "Pidió una foto y el asistente agregó un enlace.", expected: "Hay un bloque de foto y ningún enlace."
      } })
    end
end
