require "test_helper"
require "turbo/broadcastable/test_helper"

class Assistant::Tools::SetKindTest < ActiveSupport::TestCase
  include Turbo::Broadcastable::TestHelper

  setup do
    @conversation = assistant_conversations(:on_draft)
    @tool = Assistant::Tools::SetKind.new(@conversation)
  end

  test "it offers the kinds, in order" do
    assert_equal [ "General", "Personal de empresa", "Decisiones" ], @tool.definition.dig(:input_schema, :properties, :kind, :enum)
  end

  test "it sets the draft's kind and redraws the pill on every form open on the card" do
    streams = capture_turbo_stream_broadcasts([ topics(:new_draft), :editors ]) do
      assert_equal "Kind set.", @tool.call("kind" => "Decisiones")
    end

    assert_equal kinds(:decisions), topics(:new_draft).reload.kind
    assert_equal "topic_kind", streams.sole["target"]
  end

  test "a kind that isn't there is an error for Claude" do
    error = assert_raises(Assistant::Tools::Error) { @tool.call("kind" => "Chismes") }

    assert_equal "There's no kind called Chismes.", error.message
  end
end
