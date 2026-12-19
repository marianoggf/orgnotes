require "test_helper"

class Shares::CardsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @mariano = users(:mariano)
    @share = Share.create!(user: @mariano, text: "El techista cobra $850.000", files: [ stored("nota_de_voz.opus"), stored("photo.jpg") ])
    sign_in_as @mariano
  end

  test "a new card asks which company it's for" do
    get new_share_card_url(@share)

    assert_response :success
    assert_select ".share h1", "¿En qué empresa?"
    assert_equal [ "Aldea S.A.", "Bosque SAS" ], css_select(".share-company b").map(&:text)
    assert_select "form[action='#{share_card_path(@share)}'] input[name=organization_id][value=bosque]"
  end

  test "picking a card opens its form with what was shared waiting in the assistant's field, and nothing on the card" do
    assert_no_difference(-> { topics(:shed).blocks.count }) { post share_card_url(@share), params: { topic_id: topics(:shed).id } }

    draft = topics(:shed).draft_copy
    assert_redirected_to edit_topic_url(draft)
    assert_response :see_other
    follow_redirect!

    assert_select "form.instruction textarea", "Sumá estos archivos y lo que dicen. «El techista cobra $850.000»"
    assert_equal %w[ nota_de_voz.opus photo.jpg ], css_select(".attach-item[data-offered] .attach-name").map(&:text)
    assert_select ".attach-item[data-offered] .attach-thumb em", "OPUS"
    assert_select ".attach-item[data-offered] img"
    assert_equal @share.blobs, Assistant::Message.offered_files(css_select("input[name='file_ids[]']").map { |input| input["value"] })
    assert_select "label.attach-transcribe", "Transcribirlo, así el asistente sabe qué dice" do
      assert_select "input[type=hidden][name=transcribe][value='0']"
      assert_select "input[type=checkbox][name=transcribe][value='1'][checked]"
    end
  end

  test "an audio that was already transcribed comes without the box" do
    audio = @share.blobs.first
    audio.update!(metadata: audio.metadata.merge("transcript" => "Hola"))

    post share_card_url(@share), params: { topic_id: topics(:shed).id }
    follow_redirect!

    assert_select "label.attach-transcribe", 0
  end

  test "a new card opens in the company picked, with what to do written for a new card" do
    assert_difference -> { organizations(:bosque).topics.where(draft: true).count } do
      post share_card_url(@share), params: { organization_id: "bosque" }
    end

    draft = organizations(:bosque).topics.where(draft: true, creator: @mariano).last
    assert_redirected_to edit_topic_url(draft)
    follow_redirect!
    assert_select "form.instruction textarea", "Armá una tarjeta con estos archivos y lo que dicen. «El techista cobra $850.000»"
  end

  test "opened again, the form no longer has it waiting" do
    post share_card_url(@share), params: { topic_id: topics(:shed).id }
    follow_redirect!
    get edit_topic_url(topics(:shed).draft_copy)

    assert_select ".attach-item[data-offered]", 0
    assert_select "form.instruction textarea", ""
  end

  test "a card the user doesn't see, or someone else's share, isn't there" do
    post share_card_url(@share), params: { topic_id: topics(:others_idea).id }
    assert_response :not_found

    post share_card_url(Share.create!(user: users(:ana), text: "De Ana")), params: { topic_id: topics(:shed).id }
    assert_response :not_found
  end
end
