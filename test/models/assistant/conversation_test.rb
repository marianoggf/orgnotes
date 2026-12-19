require "test_helper"
require "turbo/broadcastable/test_helper"

class Assistant::ConversationTest < ActiveSupport::TestCase
  include ActionDispatch::TestProcess::FixtureFile
  include Turbo::Broadcastable::TestHelper

  setup do
    @form = assistant_conversations(:on_draft)
    @questions = assistant_conversations(:on_aldea)
  end

  test "on the form, what the user says goes with the card as it is" do
    topics(:new_draft).blocks.create!(type: "Block::Text", content: "Hola")

    message = @form.ask("  Agregá una lista  ")

    assert_equal "Agregá una lista", message.text
    text = message.content.last["text"]
    assert_match "<card>", text
    assert_match %("type":"text","text":"Hola"), text
    assert text.end_with?("Agregá una lista")
  end

  test "on an organization's page it's just the question, and nothing empty is sent" do
    assert_equal [ { "type" => "text", "text" => "¿Quién firma?" } ], @questions.ask("¿Quién firma?").content
    assert_nil @questions.ask("  ")
  end

  test "a new card's first save by the assistant brings Publicar and the card's three dots to the form" do
    instruction = @form.ask("Ponele un título")
    claude_answers(@form,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "set_title", input: { title: "Vacas" } }),
      claude_message(:end_turn, { type: "text", text: "Listo." }))

    streams = capture_turbo_stream_broadcasts(@form.stream) { @form.reply_to(instruction) }

    card = topics(:new_draft).reload.original
    publication = streams.find { |stream| stream["target"] == "card_publication" }
    assert_equal "Publicar", publication.css("button.publish").text
    menu = streams.find { |stream| stream["target"] == "card_menu" }
    assert_equal "morph", menu["method"], "a modal open in the menu stays open"
    assert_equal "/topics/#{card.id}", menu.css("#card_menu").first["data-card-path"]
    assert menu.css(".show-video").any?
  end

  test "it runs the tools it calls, then answers" do
    instruction = @form.ask("Una lista de tareas")
    fake = claude_answers(@form,
      claude_message(:tool_use,
        { type: "text", text: "Agrego." },
        { type: "tool_use", id: "t1", name: "add_block", input: { type: "todo", todos: [ { text: "Llamar", done: false } ] } },
        { type: "tool_use", id: "t2", name: "set_title", input: { title: "Pendientes" } }),
      claude_message(:end_turn, { type: "text", text: "Listo." }))

    with_ai_model("opus") { @form.reply_to(instruction) }

    assert_equal "Pendientes", topics(:new_draft).reload.title
    assert_equal [ [ [ false, "Llamar" ] ] ], topics(:new_draft).blocks.map(&:content)
    assert_equal "Listo.", @form.messages.last.text
    call = @form.messages.last.api_call
    assert_equal [ "msg_test", "claude-haiku-5-5", "end_turn" ], call.values_at("id", "model", "stop_reason")
    assert_equal 1, call.dig("usage", "output_tokens")
    assert_kind_of Numeric, call["seconds"]
    results = @form.messages.where(role: "user").last.content
    assert_equal [ "t1", "t2" ], results.map { |result| result["tool_use_id"] }
    assert_match "Added. Its id is", results.first["content"]

    request = fake.requests.last
    assert_equal "claude-opus-5-5", request[:model]
    assert_equal :default, request[:fallbacks]
    assert_equal({ type: "ephemeral" }, request[:system_].first[:cache_control])
    assert_includes request[:tools].map { |tool| tool[:name] }, "add_block"
    assert_includes request[:tools].map { |tool| tool[:name] }, "ask"
    assert_includes request[:tools].map { |tool| tool[:name] }, "web_search"
    assert_equal %w[ user assistant user ], request[:messages].map { |message| message[:role] }
  end

  test "a tool that fails tells Claude why, and the run goes on" do
    instruction = @form.ask("Cambiá el bloque 0")
    claude_answers(@form,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "replace_block", input: { block_id: "0", text: "x" } }),
      claude_message(:end_turn, { type: "text", text: "No encontré ese bloque." }))

    @form.reply_to(instruction)

    result = @form.messages.where(role: "user").last.content.first
    assert result["is_error"]
    assert_match "There's no block with id \"0\"", result["content"]
  end

  test "on an organization's page it only reads" do
    Setting.current.update!(proposals: true)
    instruction = @questions.ask("¿Cómo está Bosque?")
    fake = claude_answers(@questions,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "read_organization", input: { organization_id: "bosque" } }),
      claude_message(:end_turn, { type: "text", text: "Bosque alquila un galpón." }))

    with_ai_model("opus") { @questions.reply_to(instruction) }

    assert_equal %w[ read_organization request_file offer_card offer_reorganization web_search ], fake.requests.first[:tools].map { |tool| tool[:name] }
    assert_match "$1.200.000", @questions.messages.where(role: "user").last.content.first["content"]
    assert_equal "Bosque alquila un galpón.", @questions.messages.last.text
  end

  test "while the proposals are off, the widget can't offer to tidy up the cards, and an answer that did shows no button for it" do
    instruction = @questions.ask("Ordename las tarjetas, hay mucho lío")
    fake = claude_answers(@questions,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "offer_reorganization", input: { instruction: "Ordená las tarjetas" } }),
      claude_message(:end_turn, { type: "text", text: "Veo dos tarjetas repetidas." }))

    streams = capture_turbo_stream_broadcasts(@questions.stream) { @questions.reply_to(instruction) }

    assert_not_includes fake.requests.first[:tools].map { |tool| tool[:name] }, "offer_reorganization"
    assert_no_match "offer_reorganization", fake.requests.first[:system].to_s
    assert_empty streams.flat_map { |stream| stream.css(".ai-offers form[action='/organizations/aldea/reorganization']") }
  end

  test "told something the cards don't have, its answer carries a button per card it offers, opening its form with the instruction" do
    instruction = @questions.ask("El contador ahora es Juan Pérez, y compramos un tractor")
    claude_answers(@questions,
      claude_message(:tool_use,
        { type: "tool_use", id: "t1", name: "offer_card", input: { topic_id: topics(:people).id.to_s, instruction: "Agregá que el contador es Juan Pérez" } },
        { type: "tool_use", id: "t2", name: "offer_card", input: { topic_id: topics(:people).id.to_s, instruction: "Otra vez" } },
        { type: "tool_use", id: "t3", name: "offer_card", input: { topic_id: topics(:shed).id.to_s, instruction: "De otra empresa" } },
        { type: "tool_use", id: "t4", name: "offer_card", input: { instruction: "Anotá que compramos un tractor" } }),
      claude_message(:end_turn, { type: "text", text: "Las tarjetas no lo dicen." }))

    streams = capture_turbo_stream_broadcasts(@questions.stream) { @questions.reply_to(instruction) }

    bubble = streams.sole
    assert_equal "Las tarjetas no lo dicen.", bubble.css(".ai-it").children.first.text
    forms = bubble.css(".ai-it .ai-offers form[action='/organizations/aldea/topics']")
    assert_equal [ "Actualizar «Con quién hablar»", "Crear tarjeta" ], forms.map { |form| form.at_css("button.ai-offer").text }
    assert_equal [ topics(:people).id.to_s, nil ], forms.map { |form| form.at_css("input[name=original_id]")&.[]("value") }
    assert_equal [ "Agregá que el contador es Juan Pérez", "Anotá que compramos un tractor" ], forms.map { |form| form.at_css("input[name=instruction]")["value"] }
  end

  test "asked to tidy up the cards, its answer carries a button that opens the proposal with what was asked" do
    Setting.current.update!(proposals: true)
    instruction = @questions.ask("Ordename las tarjetas, hay mucho lío")
    claude_answers(@questions,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "offer_reorganization", input: { instruction: "Ordená las tarjetas" } }),
      claude_message(:end_turn, { type: "text", text: "Veo dos tarjetas repetidas." }))

    streams = capture_turbo_stream_broadcasts(@questions.stream) { @questions.reply_to(instruction) }

    form = streams.sole.at_css(".ai-it .ai-offers form[action='/organizations/aldea/reorganization']")
    assert_equal "Ver la propuesta para ordenar", form.at_css("button.ai-offer").text
    assert_match "no es para pelotudear", form["data-turbo-confirm"]
    assert_equal "Ordená las tarjetas", form.at_css("input[name=instruction]")["value"]
    assert_nil @questions.messages.last.offers.first
  end

  test "on a reorganization, it writes the list of changes and draws it again, changing no card" do
    instruction = Organization::Reorganization.start(organizations(:aldea), users(:mariano))
    conversation = instruction.conversation
    claude_answers(conversation,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "propose_reorganization", input: {
        summary: "Una tarjeta con un nombre largo.",
        changes: [ { verb: "rename", what: "«A qué se dedican» → «Qué hacen»", why: "Más corto.", cards: [ { topic_id: topics(:about).id.to_s, title: "Qué hacen" } ] } ]
      } }),
      claude_message(:end_turn, { type: "text", text: "Propuse un cambio." }))

    streams = capture_turbo_stream_broadcasts(conversation.stream) { conversation.reply_to(instruction) }

    assert_equal "Una tarjeta con un nombre largo.", conversation.reorganization.reload.summary
    assert_equal "A qué se dedican", topics(:about).reload.title
    redrawn = streams.select { |stream| stream["target"] == "reorganization_changes" }
    assert_equal "Una tarjeta con un nombre largo.", redrawn.last.at_css(".reorganization-summary").text
    assert_equal "«A qué se dedican» → «Qué hacen»", redrawn.last.at_css(".change-what").text
    assert_equal "Armo la propuesta…", streams.find { |stream| stream["target"] == "instruction_bar" }.at_css("em").text
    assert_equal "done", streams.select { |stream| stream["target"] == "instruction_bar" }.last.at_css(".instruction-bar")["data-state"]
    assert streams.none? { |stream| stream["target"] == "assistant_thread" }
  end

  test "on a reorganization, the list it draws in the job says whose card it suggests deleting" do
    topics(:papers).update_columns(creator_id: users(:ana).id)
    instruction = Organization::Reorganization.start(organizations(:aldea), users(:mariano))
    conversation = instruction.conversation
    claude_answers(conversation,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "propose_reorganization", input: {
        summary: "Una repetida.", changes: [ { verb: "delete", what: "«Papeles»", why: "Está repetida.", topic_id: topics(:papers).id.to_s } ]
      } }),
      claude_message(:end_turn, { type: "text", text: "Propuse un cambio." }))

    streams = capture_turbo_stream_broadcasts(conversation.stream) { conversation.reply_to(instruction) }

    redrawn = streams.select { |stream| stream["target"] == "reorganization_changes" }
    assert_includes redrawn.last.at_css(".change-warn").text, users(:ana).first_name
  end

  test "on a reorganization, it thinks harder, reads the parts by their ids, gets its proposal with each message and doesn't search the web" do
    reorganization = Organization::Reorganization.start(organizations(:aldea), users(:mariano)).conversation.reorganization
    reorganization.update!(summary: "Antes", proposed: [ { "verb" => "delete", "what" => "«Papeles»", "why" => "x", "topic_id" => topics(:papers).id.to_s } ])
    conversation = reorganization.conversation
    instruction = conversation.ask("No borres nada")

    fake = claude_answers(conversation, claude_message(:end_turn, { type: "text", text: "Listo." }))
    conversation.reply_to(instruction)

    request = fake.requests.sole
    assert_equal :medium, request[:output_config][:effort]
    assert_equal %w[ propose_reorganization ask ], request[:tools].map { |tool| tool[:name] }
    assert_match "You propose how to tidy up the cards of Aldea S.A.", request[:system_].first[:text]
    assert_match %("block_id":"#{blocks(:papers_picture).id}"), request[:system_].first[:text]
    assert_match %(<proposal>\n{"summary":"Antes"), instruction.content.last["text"]
  end

  test "on a reorganization, the cards' files go first in the first message, each after its line, on every request" do
    instruction = Organization::Reorganization.start(organizations(:aldea), users(:mariano))
    conversation = instruction.conversation

    fake = claude_answers(conversation,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "propose_reorganization", input: { summary: "Nada.", changes: [] } }),
      claude_message(:end_turn, { type: "text", text: "Listo." }))
    conversation.reply_to(instruction)

    firsts = fake.requests.map { |request| request[:messages].first[:content] }
    assert_equal 2, firsts.size
    assert_equal firsts.first, firsts.last
    line, picture = firsts.first.first(2)
    assert_equal %(Card "Papeles" (topic_id #{topics(:papers).id}), block #{blocks(:papers_picture).id}, file "photo.jpg":), line[:text]
    assert_equal "image", picture[:type]
    assert_equal "image/jpeg", picture[:source][:media_type]
    assert_no_match "photo.jpg", instruction.reload.content.to_json
  end

  test "a reorganization the assistant can't apply comes back to it as an error" do
    instruction = Organization::Reorganization.start(organizations(:aldea), users(:mariano))
    conversation = instruction.conversation
    fake = claude_answers(conversation,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "propose_reorganization", input: {
        summary: "x", changes: [ { verb: "delete", what: "x", why: "y", topic_id: topics(:shed).id.to_s } ]
      } }),
      claude_message(:end_turn, { type: "text", text: "Perdón." }))

    conversation.reply_to(instruction)

    result = fake.requests.last[:messages].last[:content].sole
    assert result[:is_error]
    assert_match "Give the topic_id of the card to suggest deleting", result[:content]
    assert_empty conversation.reorganization.reload.proposed
  end

  test "a file uploaded to the widget goes along with the card it offers, as the same stored file" do
    instruction = @questions.ask("Te mando el acta")
    claude_answers(@questions,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "request_file", input: { kind: "pdf", ask: "Subí el acta." } }))
    @questions.reply_to(instruction)
    upload = @questions.ask("", file: fixture_file_upload("acta.pdf", "application/pdf"))
    claude_answers(@questions,
      claude_message(:tool_use, { type: "tool_use", id: "t2", name: "offer_card",
        input: { topic_id: topics(:papers).id.to_s, instruction: "Poné este documento en la tarjeta", files: [ "acta.pdf" ] } }),
      claude_message(:end_turn, { type: "text", text: "El botón la lleva a Papeles." }))

    streams = capture_turbo_stream_broadcasts(@questions.stream) { @questions.reply_to(upload) }

    form = streams.sole.at_css(".ai-offers form[action='/organizations/aldea/topics']")
    assert_equal "Actualizar «Papeles»", form.at_css("button.ai-offer").text
    ids = form.css("input[name='file_ids[]']").map { |input| input["value"] }
    assert_equal [ upload.file.blob ], Assistant::Message.offered_files(ids)
  end

  test "an answer to a plain question, or to an earlier message's offers, carries no buttons" do
    instruction = @questions.ask("Compramos un tractor")
    claude_answers(@questions,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "offer_card", input: { instruction: "Anotá el tractor" } }),
      claude_message(:end_turn, { type: "text", text: "No está." }))
    @questions.reply_to(instruction)
    assert_equal 1, @questions.messages.last.offers.size

    instruction = @questions.ask("¿Quién firma?")
    claude_answers(@questions, claude_message(:end_turn, { type: "text", text: "Ana." }))
    streams = capture_turbo_stream_broadcasts(@questions.stream) { @questions.reply_to(instruction) }

    assert_empty streams.sole.css(".ai-offers")
  end

  test "a file request waits for the file, which goes back with the answer" do
    instruction = @questions.ask("Mirá la foto del acta")
    claude_answers(@questions,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "request_file", input: { kind: "image", ask: "Subí la foto." } }))
    @questions.reply_to(instruction)

    asking = @questions.waiting
    assert_equal "Subí la foto.", asking.text

    upload = @questions.ask("", file: fixture_file_upload("photo.jpg", "image/jpeg"))
    assert_nil @questions.waiting
    assert_equal "📎 photo.jpg", upload.text
    result = upload.to_api[:content].first
    assert_equal "t1", result[:tool_use_id]
    assert_equal "image/jpeg", result[:content].last[:source][:media_type]
    assert_equal file_fixture("photo.jpg").binread, Base64.strict_decode64(result[:content].last[:source][:data])
  end

  test "files attached in the field go along before the words, each under its name" do
    message = @form.ask("Sumá las tareas", files: [ fixture_file_upload("acta.pdf", "application/pdf"), fixture_file_upload("photo.jpg", "image/jpeg") ])

    assert_equal "Sumá las tareas", message.text
    assert_equal %w[ acta.pdf photo.jpg ], message.files.map { |file| file.filename.to_s }
    content = message.to_api[:content]
    assert_equal [ "text", "document", "text", "image", "text" ], content.map { |block| block[:type] }
    assert_equal "Attached file \"acta.pdf\":", content.first[:text]
    assert_equal "application/pdf", content.second.dig(:source, :media_type)
    assert_equal file_fixture("photo.jpg").binread, Base64.strict_decode64(content.fourth.dig(:source, :data))
    assert content.last[:text].end_with?("Sumá las tareas")
  end

  test "files with no words say so, and of one Claude can't be given it's told what it says" do
    notes = Rack::Test::UploadedFile.new(StringIO.new("hola"), "text/plain", original_filename: "notas.txt")
    sheet = Rack::Test::UploadedFile.new(StringIO.new("x"), "application/vnd.ms-excel", original_filename: "gastos.xls")
    message = @form.ask("", files: [ fixture_file_upload("photo.jpg", "image/jpeg"), notes, fixture_file_upload("nota.docx", Topic::Animation::Files::WORD), sheet ])

    assert_equal "📎 photo.jpg 📎 notas.txt 📎 nota.docx 📎 gastos.xls", message.text
    assert_equal %w[ photo.jpg notas.txt nota.docx gastos.xls ], message.files.map { |file| file.filename.to_s }
    content = message.to_api[:content]
    assert_equal %w[ text image text text text text ], content.pluck(:type)
    assert_equal "Attached file \"notas.txt\": a file you can't open. What it says:\nhola", content.third[:text]
    assert content.fourth[:text].start_with?("Attached file \"nota.docx\": a file you can't open. What it says:\n")
    assert_equal "Attached file \"gastos.xls\": a file you can't read (it isn't a picture or a PDF, or it's too big): you have only its name.", content.fifth[:text]
    assert content.last[:text].end_with?("(files attached, no instruction)")
  end

  test "an audio goes as what it says, transcribed as the message is sent and kept with the file" do
    message = @form.ask("Sumá este audio", files: [ fixture_file_upload("nota_de_voz.opus", "audio/ogg") ])
    assert_nil Transcript.read(message.files.blobs.sole), "nothing is transcribed until the message goes to Claude"

    with_transcribing("El techista pasa el lunes.") do |heard|
      2.times do
        told = message.to_api[:content].first[:text]
        assert told.start_with?("Attached file \"nota_de_voz.opus\": an audio you can't play. What it says, transcribed")
        assert told.end_with?("\nEl techista pasa el lunes.")
      end
      assert_equal 1, heard.size
    end
    assert_equal "El techista pasa el lunes.", Transcript.read(message.files.blobs.sole.reload)
  end

  test "an audio the user said not to transcribe, or that couldn't be, goes with only its name" do
    quiet = @form.ask("Sumá este audio", files: [ fixture_file_upload("nota_de_voz.opus", "audio/ogg") ], transcribe: false)
    with_transcribing("no") do |heard|
      assert_equal "Attached file \"nota_de_voz.opus\": an audio you can't play, and there's no transcript of it: you have only its name.", quiet.to_api[:content].first[:text]
      assert_empty heard
    end

    failed = @form.ask("Y este", files: [ fixture_file_upload("nota_de_voz.opus", "audio/ogg") ])
    with_transcribing(Transcript::Error.new("ElevenLabs answered 401")) do |heard|
      2.times { assert failed.to_api[:content].first[:text].end_with?("you have only its name.") }
      assert_equal 1, heard.size, "it isn't tried again for the same message"
    end
  end

  test "a new message instead of the file says none came" do
    instruction = @questions.ask("Mirá la foto")
    claude_answers(@questions, claude_message(:tool_use, { type: "tool_use", id: "t1", name: "request_file", input: { kind: "pdf", ask: "Subí el PDF." } }))
    @questions.reply_to(instruction)

    content = @questions.ask("Mejor no").content

    assert_equal [ "tool_result", "text" ], content.map { |block| block["type"] }
    assert_equal "The user didn't upload a file.", content.first["content"]
  end

  test "from the card's field, a question stops the run and shows in the bubble over the card, and the bar empties" do
    instruction = @form.ask("Agregá algo")
    claude_answers(@form,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "ask", input: { question: "¿Qué querés agregar?" } }))

    streams = capture_turbo_stream_broadcasts(@form.stream) { @form.reply_to(instruction) }

    assert_equal "¿Qué querés agregar?", @form.waiting.text
    question = streams.find { |stream| stream["target"] == "instruction_question" }
    assert_equal "¿Qué querés agregar?", question.css(".ask .ask-text").text
    assert question.css(".ask button.ask-x[aria-label=Cerrar]").any?
    assert question.css(".ask-upload").none?
    assert_equal "", streams.find { |stream| stream["target"] == "instruction_bar" }.css(".instruction-bar").first["data-state"]
  end

  test "what's written next answers the question, with the card as it is then" do
    instruction = @form.ask("Agregá algo")
    claude_answers(@form,
      claude_message(:tool_use,
        { type: "tool_use", id: "t1", name: "set_title", input: { title: "Vacas" } },
        { type: "tool_use", id: "t2", name: "ask", input: { question: "¿Cuántas?" } }))
    @form.reply_to(instruction)

    answer = @form.ask("Cuarenta")

    assert_nil @form.waiting
    assert_equal [ "t1", "t2" ], answer.content.map { |block| block["tool_use_id"] }
    assert_match %("title":"Vacas"), answer.content.last["content"]
    assert answer.content.last["content"].end_with?("Cuarenta")
  end

  test "from the card's field, a file request shows in the bubble with its upload button" do
    instruction = @form.ask("Mirá el plano")
    claude_answers(@form,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "request_file", input: { kind: "pdf", ask: "Subí el plano." } }))

    streams = capture_turbo_stream_broadcasts(@form.stream) { @form.reply_to(instruction) }

    question = streams.find { |stream| stream["target"] == "instruction_question" }
    assert_equal "Subí el plano.", question.css(".ask-text").text
    assert_equal "application/pdf", question.css("button.ask-upload").first["data-instruction-accept-param"]
  end

  test "on the form, the card being edited stays out of the system prompt, so the card saving itself doesn't change it" do
    draft = topics(:papers).edit_draft
    conversation = Assistant::Conversation.create!(user: users(:mariano), organization: organizations(:aldea), topic: draft)
    before = Assistant::Prompt.new(conversation).to_s
    assert_no_match %("topic_id":#{topics(:papers).id},), before
    assert_match %("topic_id":#{topics(:people).id},), before

    draft.update!(title: "Papeles al día")
    draft.save_card

    assert_equal before, Assistant::Prompt.new(conversation.reload).to_s
    assert_match %("topic_id":#{topics(:papers).id},), Assistant::Prompt.new(@questions).to_s
  end

  test "once Claude's instructions change, the conversation starts over: what was said stays, but no longer goes to Claude" do
    instruction = @questions.ask("¿Quién firma?")
    claude_answers(@questions, claude_message(:end_turn, { type: "text", text: "Ana." }))
    @questions.reply_to(instruction)

    @questions.ask("¿Y el CUIT?")
    assert_equal 3, @questions.messages.for_claude.count

    organizations(:aldea).topics.saved.first.update!(title: "Otro título")
    @questions.ask("¿Y la dirección?")

    assert_equal [ "¿Y la dirección?" ], @questions.messages.for_claude.map(&:text)
    assert_equal 4, @questions.messages.count
  end

  test "a conversation from before its instructions were kept starts over" do
    @questions.messages.create!(role: "user", content: [ { type: "text", text: "Hola" } ], text: "Hola")

    @questions.ask("¿Quién firma?")

    assert_equal [ "¿Quién firma?" ], @questions.messages.for_claude.map(&:text)
  end

  test "where the field stands: working, asking, done or failed" do
    assert_nil @form.state
    instruction = @form.ask("Agregá algo")
    assert_equal :working, @form.state

    claude_answers(@form, claude_message(:tool_use, { type: "tool_use", id: "t1", name: "ask", input: { question: "¿Qué?" } }))
    @form.reply_to(instruction)
    assert_equal :asking, @form.state

    answer = @form.ask("Una lista")
    claude_answers(@form, claude_message(:end_turn, { type: "text", text: "Listo." }))
    @form.reply_to(answer)
    assert_equal :done, @form.state

    failing = @form.ask("Otra")
    claude_answers(@form, Anthropic::Errors::APIConnectionError.new(url: URI("https://api.anthropic.com")))
    @form.reply_to(failing)
    assert_equal :failed, @form.state
  end

  test "on the form, an answer that changed nothing shows in the bubble, and one that changed the card doesn't" do
    instruction = @form.ask("Agregá una foto")
    claude_answers(@form, claude_message(:end_turn, { type: "text", text: "No puedo crear imágenes." }))
    streams = capture_turbo_stream_broadcasts(@form.stream) { @form.reply_to(instruction) }

    bubble = streams.find { |stream| stream["target"] == "instruction_question" }
    assert_equal "No puedo crear imágenes.", bubble.css(".ask-text").text
    assert_equal "false", bubble.css(".ask").first["data-asking"]

    instruction = @form.ask("Un título")
    claude_answers(@form,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "set_title", input: { title: "Vacas" } }),
      claude_message(:end_turn, { type: "text", text: "Le puse título." }))
    streams = capture_turbo_stream_broadcasts(@form.stream) { @form.reply_to(instruction) }

    assert streams.none? { |stream| stream["target"] == "instruction_question" }
  end

  test "what it changed before a question counts for the instruction it's on" do
    instruction = @form.ask("Agregá algo")
    claude_answers(@form, claude_message(:tool_use,
      { type: "tool_use", id: "t1", name: "set_title", input: { title: "Vacas" } },
      { type: "tool_use", id: "t2", name: "ask", input: { question: "¿Cuántas?" } }))
    @form.reply_to(instruction)

    answer = @form.ask("Cuarenta")
    claude_answers(@form, claude_message(:end_turn, { type: "text", text: "Listo." }))
    @form.reply_to(answer)

    assert @form.changed_card?
  end

  test "a failed run drops what it added and says so" do
    instruction = @questions.ask("Hola")
    claude_answers(@questions,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "read_organization", input: { organization_id: "bosque" } }),
      Anthropic::Errors::APIConnectionError.new(url: URI("https://api.anthropic.com")))

    @questions.reply_to(instruction)

    assert_equal [ "user" ], @questions.messages.for_claude.pluck(:role)
    assert_equal I18n.t("assistant.unreachable"), @questions.messages.last.text
    assert_equal "notice", @questions.messages.last.role
  end

  test "stopping it while it works ends the run at its next step: what it wrote stays on the card, as one version" do
    instruction = @form.ask("Una lista de tareas")
    fake = claude_answers(@form,
      claude_message(:tool_use,
        { type: "tool_use", id: "t1", name: "set_title", input: { title: "Pendientes" } },
        { type: "tool_use", id: "t2", name: "add_block", input: { type: "text", text: "No llega" } }),
      claude_message(:end_turn, { type: "text", text: "Listo." }))
    @form.define_singleton_method(:run) { |call| super(call).tap { stop } }

    streams = capture_turbo_stream_broadcasts(@form.stream) { @form.reply_to(instruction) }

    assert_equal 1, fake.requests.size
    assert topics(:new_draft).reload.blocks.none?, "the tool after the stop doesn't run"
    assert_equal "Interrumpiste al asistente.", streams.select { |stream| stream["target"] == "instruction_question" }.last.css(".ask[data-asking=false] .ask-text").text
    assert_equal "", streams.select { |stream| stream["target"] == "instruction_bar" }.last.css(".instruction-bar").first["data-state"]
    assert_equal :stopped, @form.state
    assert_equal I18n.t("assistant.stopped"), @form.messages.find_by(role: "stop").text
    assert @form.messages.for_claude.none?, "neither the instruction nor what it added goes to Claude any more"
    assert_equal "Pendientes", topics(:new_draft).reload.title
    assert_equal "Pendientes", topics(:new_draft).original.title
  end

  test "stopped while it answers a question, the answer still goes to Claude, so its question isn't left open" do
    instruction = @form.ask("Agregá algo")
    claude_answers(@form, claude_message(:tool_use, { type: "tool_use", id: "t1", name: "ask", input: { question: "¿Qué cosa?" } }))
    @form.reply_to(instruction)
    @form.ask("Una lista")

    @form.stop

    assert_equal %w[ user assistant user ], @form.messages.for_claude.pluck(:role)
    assert_nil @form.waiting
  end

  test "there's nothing to stop when it isn't working" do
    assert_no_difference -> { @form.messages.count } do
      @form.stop
    end
  end

  test "on Haiku it asks with the web search but without the fallback" do
    instruction = @questions.ask("Hola")
    fake = claude_answers(@questions, claude_message(:end_turn, { type: "text", text: "Hola." }))

    with_ai_model("haiku") { @questions.reply_to(instruction) }

    request = fake.requests.sole
    assert_equal "claude-haiku-5-5", request[:model]
    assert_includes request[:tools].map { |tool| tool[:name] }, "web_search"
    assert_nil request[:fallbacks]
    assert_nil request[:betas]
  end

  test "a refusal says it can't help" do
    instruction = @questions.ask("Algo")
    claude_answers(@questions, claude_message(:refusal, { type: "text", text: "" }))

    @questions.reply_to(instruction)

    assert_equal I18n.t("assistant.refused"), @questions.messages.last.text
    assert_equal 1, @questions.messages.for_claude.count
  end

  test "a long web search pauses and goes on" do
    instruction = @questions.ask("¿A cuánto está el novillo?")
    fake = claude_answers(@questions,
      claude_message(:pause_turn, { type: "text", text: "Busco." }),
      claude_message(:end_turn, { type: "text", text: "A $3.000 el kilo." }))

    @questions.reply_to(instruction)

    assert_equal 2, fake.requests.size
    assert_equal "A $3.000 el kilo.", @questions.messages.last.text
  end

  test "what it says reaches the user's page, and what it changes every form open on the card" do
    instruction = @form.ask("Un título")
    claude_answers(@form,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "set_title", input: { title: "Vacas" } }),
      claude_message(:end_turn, { type: "text", text: "Listo." }))

    editors = capture_turbo_stream_broadcasts([ topics(:new_draft), :editors ]) do
      assert_turbo_stream_broadcasts @form.stream, count: 4 do
        @form.reply_to(instruction)
      end
    end

    assert_equal %w[ topic_title card_history ], editors.map { |stream| stream["target"] }
    assert editors.none? { |stream| stream["data-tab"] }, "every tab shows it, the user's too"
  end

  test "from the card's field, the card is saved before and after an instruction, so one undo takes it back" do
    draft = topics(:new_draft)
    draft.update!(title: "Vacas")
    instruction = @form.ask("Otro título")
    claude_answers(@form,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "set_title", input: { title: "Toros" } }),
      claude_message(:end_turn, { type: "text", text: "Listo." }))

    @form.reply_to(instruction)

    card = draft.reload.original
    assert_equal [ "Vacas", "Toros" ], card.versions.map(&:title)
    assert_equal users(:mariano), card.versions.last.user, "what Claude did is in the name of whoever asked"
    draft.undo
    assert_equal "Vacas", card.reload.title
  end

  test "the prompt has the organization and its saved topics" do
    prompt = Assistant::Prompt.new(@questions).to_s

    assert_match "You answer the user's questions about Aldea S.A.", prompt
    assert_match "Engorde de ganado en un campo de Mendoza.", prompt
    assert_match "Bosque SAS (bosque)", prompt
    assert_match "You help the user fill in a card", Assistant::Prompt.new(@form).to_s
  end

  test "the prompt says the assistant never deletes, and what to say: who made a card the user can't delete, or where they can" do
    topics(:shed).update!(creator: users(:ana))
    on_bosque = Assistant::Conversation.create!(user: users(:mariano), organization: organizations(:bosque))

    assert_match "You can't delete cards", Assistant::Prompt.new(on_bosque).to_s
    assert_match %("title":"El galpón","kind":"General","updated":"#{Date.current.iso8601}","created_by":"#{users(:ana).name}"), Assistant::Prompt.new(on_bosque).to_s
    assert_match "they can delete it from the app, from the three dots at the top of this form", Assistant::Prompt.new(@form).to_s

    on_shed = Assistant::Conversation.create!(user: users(:mariano), organization: organizations(:bosque), topic: topics(:shed).edit_draft)
    assert_match "only whoever created it, #{users(:ana).name}, can delete it", Assistant::Prompt.new(on_shed).to_s
  end

  test "the prompt has the user's own unpublished cards, marked, and never someone else's" do
    conversation = Assistant::Conversation.create!(user: users(:mariano), organization: organizations(:bosque))
    prompt = Assistant::Prompt.new(conversation).to_s

    assert_match %("title":"Una idea suelta","kind":"General","updated":"#{Date.current.iso8601}","unpublished":true), prompt
    assert_no_match "La idea de Ana", prompt
  end

  test "from the card's field, the run shows its steps in the bar, then empties it: the answer isn't shown" do
    conversation = @form
    instruction = conversation.ask("Una lista de tareas")
    claude_answers(conversation,
      claude_message(:tool_use,
        { type: "tool_use", id: "t1", name: "set_title", input: { title: "Pendientes" } },
        { type: "tool_use", id: "t2", name: "add_block", input: { type: "todo", todos: [ { text: "Llamar", done: false } ] } }),
      claude_message(:end_turn, { type: "text", text: "Le puse título y armé las tareas." }))

    streams = capture_turbo_stream_broadcasts(conversation.stream) { conversation.reply_to(instruction) }

    bars = streams.select { |stream| stream["target"] == "instruction_bar" }
    assert_equal [ "Le pongo título…", "Armo una lista de tareas…", "" ], bars.map { |stream| stream.css("em").text }
    assert_equal "done", bars.last.css(".instruction-bar").first["data-state"]
    assert_no_match "Descartar", bars.last.to_html
    assert streams.none? { |stream| stream["target"] == "assistant_thread" }
  end

  test "on a proposal, what the assistant changes stays on the proposal and draws it again, and the card isn't saved" do
    card = topics(:about)
    instruction = card.propose(users(:mariano))
    conversation = instruction.conversation
    proposal = card.proposal_copy
    text = proposal.blocks.first
    claude_answers(conversation,
      claude_message(:tool_use,
        { type: "tool_use", id: "t1", name: "replace_block", input: { block_id: text.id.to_s, text: "Engordan ganado en Mendoza." } },
        { type: "tool_use", id: "t2", name: "set_title", input: { title: "Engorde" } }),
      claude_message(:end_turn, { type: "text", text: "Ordené el texto." }))

    streams = capture_turbo_stream_broadcasts(conversation.stream) { conversation.reply_to(instruction) }

    assert_equal [ "Engorde", "Engordan ganado en Mendoza." ], [ proposal.reload.title, text.reload.content ]
    assert_equal [ "A qué se dedican", "Engorde de ganado en un campo de Mendoza." ], [ card.reload.title, card.blocks.first.content ]
    assert_empty card.versions
    redrawn = streams.select { |stream| stream["target"] == "proposal_card" }
    assert_equal 3, redrawn.size
    assert_equal "Engorde", redrawn.last.css("h2.proposed").text
    assert_equal "done", streams.select { |stream| stream["target"] == "instruction_bar" }.last.css(".instruction-bar").first["data-state"]
    assert streams.none? { |stream| stream["target"].in?(%w[ blocks topic_title card_history ]) }
  end

  test "on a proposal, the card's message is the proposal as it is, and the card stays out of the system prompt" do
    instruction = topics(:about).propose(users(:mariano))
    prompt = Assistant::Prompt.new(instruction.conversation).to_s

    assert_match "<card>", instruction.content.last["text"]
    assert_match "You propose improvements to a saved card", prompt
    assert_no_match "Engorde de ganado en un campo de Mendoza.", prompt
    assert_match "Con quién hablar", prompt
  end

  test "a proposal keeps the card's pictures, videos and documents" do
    instruction = topics(:papers).propose(users(:mariano))
    conversation = instruction.conversation
    picture = topics(:papers).proposal_copy.blocks.find { |block| block.is_a?(Block::Picture) }
    claude_answers(conversation,
      claude_message(:tool_use, { type: "tool_use", id: "t1", name: "remove_block", input: { block_id: picture.id.to_s } }),
      claude_message(:end_turn, { type: "text", text: "No pude." }))

    conversation.reply_to(instruction)

    result = conversation.messages.where(role: "user").last.content.first
    assert result["is_error"]
    assert_match "can't be removed", result["content"]
    assert Block.exists?(picture.id)
  end

  test "on the frequent questions it answers from them alone, with no tools, and points to a question as a link" do
    conversation = Assistant::Conversation.create!(user: users(:mariano))
    instruction = conversation.ask("¿Cómo recupero algo que borré?")
    fake = claude_answers(conversation, claude_message(:end_turn, { type: "text", text: "Mirá [[recover]], y [[nope]]." }))

    streams = capture_turbo_stream_broadcasts([ users(:mariano), :faq ]) do
      with_ai_model("opus") { conversation.reply_to(instruction) }
    end

    request = fake.requests.first
    assert_not request.key?(:tools)
    system = request[:system_].first[:text]
    assert_match "[[recover]] Borré o cambié algo sin querer, ¿lo puedo recuperar?", system
    assert_match "todas las noches se hace una copia de seguridad", system
    assert_match "Archivos protegidos por la misma sesión.", system
    assert_match "[[claude]] ¿Puedo usar la app desde Claude?", system
    assert_match "lo conectás con Affari Ferrari una sola vez", system
    assert_no_match "<svg", system, "the names with Claude's mark are the page's, not the assistant's"
    assert_no_match "Aldea", system
    assert_no_match "%{", system
    bubble = streams.last.css(".ai-it").first
    assert_equal "#recover", bubble.css("a.ai-faq-link").first["href"]
    assert_equal "Borré o cambié algo sin querer, ¿lo puedo recuperar?", bubble.css("a").text
    assert_match "[[nope]]", bubble.text
  end
end
