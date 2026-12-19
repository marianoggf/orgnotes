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

  test "from a reorganization's field it's its conversation, and only its user's" do
    conversation = Organization::Reorganization.start(organizations(:aldea), users(:mariano)).conversation

    assert_enqueued_with(job: Assistant::ReplyJob) do
      post assistant_messages_url, params: { reorganization_id: conversation.reorganization_id, text: "No juntes nada" }, as: :turbo_stream
    end
    assert_match "No juntes nada", conversation.messages.last.content.last["text"]
    assert_select "turbo-stream[target=assistant_thread]", 0

    sign_in_as users(:ana)
    post assistant_messages_url, params: { reorganization_id: conversation.reorganization_id, text: "Hola" }, as: :turbo_stream
    assert_response :not_found
  end

  test "later messages go on in the same conversation" do
    conversation = assistant_conversations(:on_aldea)

    assert_no_difference "Assistant::Conversation.count" do
      post assistant_messages_url, params: { organization_id: "aldea", conversation_id: conversation.id, text: "¿Y el CUIT?" }, as: :turbo_stream
    end
    assert_equal "¿Y el CUIT?", conversation.messages.last.text
  end

  test "from the card's field it's the draft's conversation, and the bar says nothing until the first step" do
    assert_no_difference "Assistant::Conversation.count" do
      post assistant_messages_url, params: { topic_id: topics(:new_draft).id, text: "Una lista" }, as: :turbo_stream
    end

    assert_equal "Una lista", assistant_conversations(:on_draft).messages.last.text
    assert_select "turbo-stream", count: 0
  end

  test "the files attached in the card's field go with the message" do
    post assistant_messages_url, params: { topic_id: topics(:new_draft).id, text: "Sumá las tareas",
      files: [ fixture_file_upload("acta.pdf", "application/pdf"), fixture_file_upload("photo.jpg", "image/jpeg") ] }

    message = assistant_conversations(:on_draft).messages.last
    assert_equal "Sumá las tareas", message.text
    assert_equal %w[ acta.pdf photo.jpg ], message.files.map { |file| file.filename.to_s }
  end

  test "a file the widget offered along with the card goes with the message as the same stored file, and one it didn't give stays out" do
    blob = ActiveStorage::Blob.create_and_upload!(io: file_fixture("acta.pdf").open, filename: "acta.pdf", content_type: "application/pdf")
    post assistant_messages_url, params: { topic_id: topics(:new_draft).id, text: "Poné este documento en la tarjeta",
      file_ids: [ blob.signed_id(purpose: :offered_file), blob.signed_id ] }

    message = assistant_conversations(:on_draft).messages.last
    assert_equal [ blob ], message.files.blobs
    assert_equal "Attached file \"acta.pdf\":", message.content.first["text"]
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

  test "the widget is on the organization's page, not on the form" do
    get edit_topic_url(topics(:new_draft))
    assert_select ".ai", count: 0

    get organization_url(organizations(:aldea))
    assert_select ".ai textarea[placeholder='Preguntame sobre Aldea S.A.']"
  end

  test "on the frequent questions a first message starts a conversation with no organization" do
    assert_enqueued_with(job: Assistant::ReplyJob) do
      post assistant_messages_url, params: { faq: true, text: "¿Cómo busco?" }, as: :turbo_stream
    end

    conversation = Assistant::Conversation.last
    assert_equal [ nil, nil ], [ conversation.organization, conversation.topic ]
    assert_equal "¿Cómo busco?", conversation.messages.last.content.last["text"]
    assert_select "turbo-stream[target=assistant_thread] .ai-me", "¿Cómo busco?"
  end

  test "an audio shared from a phone is transcribed for the assistant unless the box was unticked" do
    blob = stored("nota_de_voz.opus")
    post assistant_messages_url, params: { topic_id: topics(:new_draft).id, text: "Sumá este audio", transcribe: "1", file_ids: [ blob.signed_id(purpose: :offered_file) ] }
    post assistant_messages_url, params: { topic_id: topics(:new_draft).id, text: "Y de nuevo", transcribe: "0", file_ids: [ blob.signed_id(purpose: :offered_file) ] }

    with, without = assistant_conversations(:on_draft).messages.last(2)
    assert_equal [ blob ], with.files.blobs
    assert_equal [ true, false ], [ with, without ].map { |message| message.content.first["transcribe"] }
  end
end
