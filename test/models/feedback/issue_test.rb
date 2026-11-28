require "test_helper"

class Feedback::IssueTest < ActiveSupport::TestCase
  setup do
    @feedback = users(:mariano).feedbacks.create!(comment: "Estaría bueno ordenar las tarjetas por fecha", page: "/organizations/1", revision: "abc123")
    @issue = Feedback::Issue.new(@feedback)
  end

  test "Claude reads what they wrote and the page they were on, and gives it a type and a title" do
    with_claude_answering(drafted) do |fake|
      assert_equal({ "type" => "Feature", "title" => "Ordenar las tarjetas por fecha" }, @issue.draft)
      assert_equal "What they wrote: Estaría bueno ordenar las tarjetas por fecha\n\nThe page they were on: /organizations/1",
        fake.requests.first[:messages].first[:content]
    end
  end

  test "it files the comment as written, with the page, in the user's name and with no area label" do
    sent = nil
    linear = fake_linear { |input| sent = input; "https://linear.app/marianoggf/issue/MAR-41" }

    assert_equal "https://linear.app/marianoggf/issue/MAR-41", with_claude_answering(drafted) { @issue.create(linear) }
    assert_equal [ "Ordenar las tarjetas por fecha", users(:mariano), "Feature", nil ], sent.values_at(:title, :user, :type, :area_label_id)
    assert_match "> Estaría bueno ordenar las tarjetas por fecha", sent[:description]
    assert_match "`/organizations/1`", sent[:description]
    assert_match "Pedido #{@feedback.id} · versión abc123", sent[:description]
  end

  test "without Linear's credentials Claude isn't asked, and when Claude drafts nothing it's a Bug titled with the comment" do
    assert_nil @issue.create(fake_linear(configured: false) { flunk "Linear was called" })

    with_claude_answering(claude_message(:end_turn, { type: "text", text: "No sé." })) do
      assert_equal({ "type" => "Bug", "title" => "Estaría bueno ordenar las tarjetas por fecha" }, @issue.draft)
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
      claude_message(:tool_use, { type: "tool_use", id: "d1", name: "file_issue", input: { type: "Feature", title: "Ordenar las tarjetas por fecha" } })
    end
end
