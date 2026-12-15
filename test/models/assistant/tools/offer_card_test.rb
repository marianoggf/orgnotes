require "test_helper"

class Assistant::Tools::OfferCardTest < ActiveSupport::TestCase
  setup do
    @conversation = assistant_conversations(:on_aldea)
    @tool = Assistant::Tools::OfferCard.new(@conversation)
  end

  test "it offers a card of the organization, or a new one, and changes nothing" do
    assert_no_difference -> { Topic.count } do
      assert_equal %(Offered: a button under your answer opens "Papeles" with that instruction.),
        @tool.call("topic_id" => topics(:papers).id.to_s, "instruction" => "Agregá que el CUIT cambió")
      assert_equal "Offered: a button under your answer opens a new card with that instruction.",
        @tool.call("instruction" => "Anotá que compramos un tractor")
    end
  end

  test "a file uploaded in the conversation goes along by its name, and one that wasn't is an error for Claude" do
    @conversation.messages.create!(role: "user", content: [], text: "📎 acta.pdf",
      file: { io: file_fixture("acta.pdf").open, filename: "acta.pdf", content_type: "application/pdf" })

    assert_equal %(Offered: a button under your answer opens "Papeles" with that instruction and "acta.pdf".),
      @tool.call("topic_id" => topics(:papers).id.to_s, "instruction" => "Poné este documento en la tarjeta", "files" => [ "acta.pdf" ])
    error = assert_raises(Assistant::Tools::Error) { @tool.call("instruction" => "Poné este documento", "files" => [ "otro.pdf" ]) }
    assert_equal %(No file called "otro.pdf" was uploaded. Uploaded: acta.pdf.), error.message
  end

  test "a card of another organization is an error for Claude" do
    error = assert_raises(Assistant::Tools::Error) { @tool.call("topic_id" => topics(:shed).id.to_s, "instruction" => "Agregá algo") }

    assert_equal %(Aldea S.A. has no card with topic_id "#{topics(:shed).id}".), error.message
  end

  test "an unpublished card is offered only to its creator" do
    tool = Assistant::Tools::OfferCard.new(Assistant::Conversation.create!(user: users(:mariano), organization: organizations(:bosque)))

    assert_match "Una idea suelta", tool.call("topic_id" => topics(:idea).id.to_s, "instruction" => "Agregá algo")
    assert_raises(Assistant::Tools::Error) { tool.call("topic_id" => topics(:others_idea).id.to_s, "instruction" => "Agregá algo") }
  end

  test "an offer takes the instruction" do
    error = assert_raises(Assistant::Tools::Error) { @tool.call("topic_id" => topics(:papers).id.to_s, "instruction" => " ") }

    assert_equal "Give the instruction for the card's assistant.", error.message
  end

  test "the card form's assistant doesn't have it" do
    assert_includes Assistant::Tools.for(assistant_conversations(:on_aldea)).map(&:class), Assistant::Tools::OfferCard
    assert_not_includes Assistant::Tools.for(assistant_conversations(:on_draft)).map(&:class), Assistant::Tools::OfferCard
  end
end
