require "test_helper"

class Topics::InstructionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:mariano)
    @conversation = assistant_conversations(:on_draft)
    @draft = topics(:new_draft)
  end

  test "while a reply is on its way it says so, and leaves the card alone" do
    @conversation.messages.create!(role: "user", content: [ { type: "text", text: "Una lista" } ], text: "Una lista")

    get topic_instruction_url(@draft), as: :turbo_stream

    assert_select "turbo-stream[target=instruction_bar] .instruction-bar[data-state=working]"
    assert_select "turbo-stream[target=blocks]", count: 0
  end

  test "the field's × stops the assistant while it works, and the bubble says so" do
    @conversation.messages.create!(role: "user", content: [ { type: "text", text: "Una lista" } ], text: "Una lista")

    delete topic_instruction_url(@draft), as: :turbo_stream

    assert_equal :stopped, @conversation.state
    assert_select "turbo-stream[target=instruction_question] .ask[data-asking=false] .ask-text", "Interrumpiste al asistente."
    assert_select "turbo-stream[target=instruction_bar] .instruction-bar[data-state='']"
    assert_select "turbo-stream[target=blocks]"
  end

  test "a question waiting comes back in the bubble, with the card drawn again" do
    @conversation.messages.create!(role: "user", content: [ { type: "text", text: "Agregá algo" } ], text: "Agregá algo")
    @conversation.messages.create!(role: "assistant", text: "¿Qué cosa?",
      content: [ { type: "tool_use", id: "t1", name: "ask", input: { question: "¿Qué cosa?" } } ])

    get topic_instruction_url(@draft), as: :turbo_stream

    assert_select "turbo-stream[target=instruction_question] .ask[data-asking=true] .ask-text", "¿Qué cosa?"
    assert_select "turbo-stream[target=instruction_bar] .instruction-bar[data-state='']"
    assert_select "turbo-stream[target=blocks]"
    assert_select "turbo-stream[target=topic_title]"
  end

  test "an answer that changed nothing comes back in the bubble, not asking" do
    @conversation.messages.create!(role: "user", content: [ { type: "text", text: "Una foto" } ], text: "Una foto")
    @conversation.messages.create!(role: "assistant", text: "No puedo crear imágenes.", content: [ { type: "text", text: "No puedo crear imágenes." } ])

    get topic_instruction_url(@draft), as: :turbo_stream

    assert_select "turbo-stream[target=instruction_bar] .instruction-bar[data-state=done]"
    assert_select "turbo-stream[target=instruction_question] .ask[data-asking=false] .ask-text", "No puedo crear imágenes."
  end

  test "on a proposal, the proposal is drawn again instead of the form's card" do
    instruction = topics(:about).propose(users(:mariano))
    instruction.conversation.messages.create!(role: "assistant", text: "Listo.", content: [ { type: "text", text: "Listo." } ])

    get topic_instruction_url(topics(:about).proposal_copy), as: :turbo_stream

    assert_select "turbo-stream[target=proposal_card] #proposal_card h2", "A qué se dedican"
    assert_select "turbo-stream[target=blocks]", 0
  end

  test "a draft only" do
    get topic_instruction_url(topics(:papers)), as: :turbo_stream

    assert_response :not_found
  end
end
