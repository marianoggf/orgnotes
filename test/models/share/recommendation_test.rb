require "test_helper"

class Share::RecommendationTest < ActiveSupport::TestCase
  setup { @mariano = users(:mariano) }

  def picks(*cards)
    claude_message(:end_turn, { type: "text", text: { cards: cards }.to_json })
  end

  def recommending(share, *responses)
    recommendation = Share::Recommendation.new(share)
    [ recommendation, claude_answers(recommendation, *responses) ]
  end

  test "Claude reads every organization's cards the user sees, and what was shared" do
    share = Share.create!(user: @mariano, text: "El techista cobra $850.000")
    recommendation, fake = recommending(share, picks({ topic_id: topics(:shed).id, reason: " Habla del galpón " }))

    with_ai_model("opus") do
      assert_equal [ { "topic_id" => topics(:shed).id, "reason" => "Habla del galpón" } ], recommendation.results
    end
    assert_nil recommendation.error

    request = fake.requests.sole
    assert_equal "claude-opus-5-5", request[:model]
    assert_equal :json_schema, request.dig(:output_config, :format_, :type)
    prompt = request[:system_].sole
    assert_equal({ type: "ephemeral" }, prompt[:cache_control])
    assert_match %("topic_id":#{topics(:papers).id}), prompt[:text]
    assert_match %("topic_id":#{topics(:shed).id}), prompt[:text], "the other organization's cards too"
    assert_match %("topic_id":#{topics(:idea).id}), prompt[:text], "their own unpublished card"
    assert_no_match %("topic_id":#{topics(:others_idea).id}), prompt[:text]
    assert_equal [ "Shared text:\nEl techista cobra $850.000", "Which cards could this go on?" ], request[:messages].sole[:content].pluck(:text)
  end

  test "a picture and a PDF go as they are, a Word file as its text, an audio as what it says" do
    audio = stored("nota_de_voz.opus")
    audio.update!(metadata: audio.metadata.merge("transcript" => "Hay que cambiar seis chapas."))
    share = Share.create!(user: @mariano, files: [ stored("photo.jpg"), stored("acta.pdf"), stored("nota.docx"), audio ])
    recommendation, fake = recommending(share, picks)

    recommendation.results

    content = fake.requests.sole[:messages].sole[:content]
    assert_equal %w[ text image text document text text text text ], content.pluck(:type)
    assert_equal "Shared file \"photo.jpg\":", content.first[:text]
    assert_equal "application/pdf", content.fourth.dig(:source, :media_type)
    assert_equal "Shared file \"nota.docx\":", content.fifth[:text]
    assert_equal "Shared audio \"nota_de_voz.opus\", transcribed:\nHay que cambiar seis chapas.", content[6][:text]
  end

  test "of a file it can't read, and of an audio nobody could transcribe, it's told there's only the name" do
    sheet = ActiveStorage::Blob.create_and_upload!(io: StringIO.new("x"), filename: "Gastos galpón.xlsx", content_type: "application/vnd.ms-excel", identify: false)
    share = Share.create!(user: @mariano, files: [ sheet, stored("nota_de_voz.opus") ])
    recommendation, fake = recommending(share, picks)

    recommendation.results

    texts = fake.requests.sole[:messages].sole[:content].pluck(:text)
    assert_includes texts, "Shared audio \"nota_de_voz.opus\": nothing could be made out in it."
    assert_includes texts, "Shared file \"Gastos galpón.xlsx\": it can't be read, so there's only its name."
  end

  test "three at most, once each, only cards the user sees, and never one it already recommended" do
    share = Share.create!(user: @mariano, text: "x", recommended: [ [ { "topic_id" => topics(:shed).id, "reason" => "antes" } ] ])
    recommendation, fake = recommending(share, picks(
      { topic_id: topics(:shed).id, reason: "otra vez" }, { topic_id: topics(:others_idea).id, reason: "ajena" }, { topic_id: 0, reason: "no existe" },
      { topic_id: topics(:new_draft).id, reason: "un borrador" },
      { topic_id: topics(:about).id, reason: "1" }, { topic_id: topics(:about).id, reason: "repetida" },
      { topic_id: topics(:people).id, reason: "2" }, { topic_id: topics(:papers).id, reason: "3" }, { topic_id: topics(:idea).id, reason: "4" }))

    assert_equal [ topics(:about).id, topics(:people).id, topics(:papers).id ], recommendation.results.pluck("topic_id")
    assert_match "You already recommended the cards with topic_id #{topics(:shed).id}: pick others.", fake.requests.sole[:messages].sole[:content].last[:text]
  end

  test "when Claude refuses, fails or answers something else, there are no cards and it says why" do
    share = Share.create!(user: @mariano, text: "x")

    { claude_message(:refusal) => "refused", claude_message(:end_turn, { type: "text", text: "no sé" }) => "failed",
      Anthropic::Errors::APIConnectionError.new(url: URI("https://api.anthropic.com"), request: nil) => "unreachable" }.each do |response, error|
      recommendation, = recommending(share, response)
      assert_empty recommendation.results
      assert_equal error, recommendation.error
    end
  end
end
