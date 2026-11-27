require "test_helper"

class Assistant::MessagesControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup { sign_in_as users(:mariano) }

  test "on an organization's page a first message starts a conversation and queues the reply" do
    assert_difference "Assistant::Conversation.count" do
      assert_enqueued_with(job: Assistant::ReplyJob) do
        post assistant_messages_url, params: { organization_id: "aldea", text: "¿Quién firma?" }, as: :turbo_stream
      end
    end

    conversation = Assistant::Conversation.last
    assert_equal [ organizations(:aldea), nil ], [ conversation.organization, conversation.topic ]
    assert_select "turbo-stream[target=assistant_thread] .ai-me", "¿Quién firma?"
    assert_select "turbo-stream[target=assistant_conversation] input[value='#{conversation.id}']"
  end

  test "later messages go on in the same conversation" do
    conversation = assistant_conversations(:on_aldea)

    assert_no_difference "Assistant::Conversation.count" do
      post assistant_messages_url, params: { organization_id: "aldea", conversation_id: conversation.id, text: "¿Y el CUIT?" }, as: :turbo_stream
    end
    assert_equal "¿Y el CUIT?", conversation.messages.last.text
  end

  test "on the form it's the draft's conversation" do
    assert_no_difference "Assistant::Conversation.count" do
      post assistant_messages_url, params: { organization_id: "aldea", topic_id: topics(:new_draft).id, text: "Una lista" }, as: :turbo_stream
    end
    assert_equal "Una lista", assistant_conversations(:on_draft).messages.last.text
  end

  test "from a card's page the question says which card is open" do
    post assistant_messages_url, params: { organization_id: "aldea", open_topic_id: topics(:people).id, text: "¿A quién llamo?" }, as: :turbo_stream

    assert_match %(<open_card>{"topic_id":#{topics(:people).id},"title":"Con quién hablar"}</open_card>), Assistant::Message.last.content.last["text"]
  end

  test "a card from another organization isn't said to be open" do
    post assistant_messages_url, params: { organization_id: "aldea", open_topic_id: topics(:shed).id, text: "¿A quién llamo?" }, as: :turbo_stream

    assert_equal "¿A quién llamo?", Assistant::Message.last.content.last["text"]
  end

  test "a saved topic has no assistant" do
    post assistant_messages_url, params: { organization_id: "aldea", topic_id: topics(:about).id, text: "Hola" }, as: :turbo_stream

    assert_response :not_found
  end

  test "nothing to send sends nothing" do
    assert_no_enqueued_jobs do
      post assistant_messages_url, params: { organization_id: "aldea", conversation_id: assistant_conversations(:on_aldea).id, text: " " }, as: :turbo_stream
    end
    assert_response :no_content
  end

  test "the widget is on the form and on the organization's page" do
    get edit_topic_url(topics(:new_draft))
    assert_select ".ai textarea[placeholder='#{I18n.t("assistant.form_placeholder")}']"

    get organization_url(organizations(:aldea))
    assert_select ".ai textarea[placeholder='Preguntame sobre Aldea S.A.']"
  end

  test "from the card's field it's the draft's other conversation, and the bar says it's reading the card" do
    post assistant_messages_url, params: { topic_id: topics(:new_draft).id, instructions: true, text: "Una lista" }, as: :turbo_stream

    assert_equal "Una lista", assistant_conversations(:instructions_on_draft).messages.last.text
    assert_empty assistant_conversations(:on_draft).messages
    assert_select "turbo-stream[target=instruction_bar] .instruction-bar[data-state=working] em", "Leo la tarjeta…"
  end

  test "Descartar puts the card back and empties the bar" do
    conversation = assistant_conversations(:instructions_on_draft)
    instruction = conversation.ask("Un título")
    topics(:new_draft).update!(title: "Vacas")

    delete assistant_message_url(instruction), as: :turbo_stream

    assert_equal "", topics(:new_draft).reload.title
    assert_select "turbo-stream[action=replace][target=topic_title]"
    assert_select "turbo-stream[action=update][target=blocks]"
    assert_select "turbo-stream[target=instruction_bar] .instruction-bar[data-state='']"
  end

  test "only an instruction from the field can be discarded" do
    message = assistant_conversations(:on_draft).ask("Una lista")

    delete assistant_message_url(message), as: :turbo_stream

    assert_response :not_found
  end
end
