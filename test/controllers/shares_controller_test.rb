require "test_helper"

class SharesControllerTest < ActionDispatch::IntegrationTest
  setup { @mariano = users(:mariano) }

  # What Android posts when the app is picked in "Compartir": no token, as it isn't one of the app's forms.
  def share(**params)
    post shares_url, params: params
  end

  test "what Android shares is kept as the user's, and its page asks where it goes" do
    sign_in_as @mariano

    assert_difference -> { @mariano.shares.count } do
      share title: "", text: "El techista cobra $850.000", files: [ fixture_file_upload("nota_de_voz.opus", "application/octet-stream") ]
    end

    share = @mariano.shares.last
    assert_redirected_to share_url(share)
    assert_response :see_other
    assert_equal "El techista cobra $850.000", share.text
    assert share.blobs.sole.audio?

    follow_redirect!
    assert_select "#share h1", "¿Dónde va esto?"
    assert_select ".share-item .share-name b", "nota_de_voz.opus"
    assert_select ".share-item audio[src]"
    assert_select ".share-text p", "El techista cobra $850.000"
    assert_select "form[action='#{share_recommendation_path(share)}'] .share-opt-ai b", "Sumarlo a una que ya existe"
    assert_select "a.share-opt[href='#{new_share_card_path(share)}'] b", "Crear una tarjeta nueva"
    assert_select "a.share-quiet[href='#{share_topics_path(share)}']", "Elegir yo la tarjeta, sin esperar"
    assert_select "turbo-cable-stream-source"
  end

  test "it's taken with the session locked, and its page asks for the PIN and comes back" do
    sign_in_as @mariano, pin: false

    share text: "Para después del PIN"

    share = @mariano.shares.last
    assert_redirected_to share_url(share)
    follow_redirect!
    assert_redirected_to new_unlock_url
    post unlock_url, params: { pin: "7391" }
    assert_redirected_to share_url(share)
  end

  test "it's taken even when the request forgery protection is on" do
    sign_in_as @mariano
    forgery = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true

    assert_difference(-> { @mariano.shares.count }) { share text: "Sin token" }
  ensure
    ActionController::Base.allow_forgery_protection = forgery
  end

  test "with no session there's nobody to keep it for: the sign-in says to share it again" do
    assert_no_difference(-> { Share.count }) { share text: "Hola" }

    assert_redirected_to new_session_url
    follow_redirect!
    assert_select ".note.alert", "Entrá a la app y compartilo de nuevo."
  end

  test "a share with nothing in it goes home and says so" do
    sign_in_as @mariano

    assert_no_difference(-> { Share.count }) { share title: " ", text: "" }

    assert_redirected_to root_url
  end

  test "a share is only its user's" do
    theirs = Share.create!(user: users(:ana), text: "De Ana")
    sign_in_as @mariano

    get share_url(theirs)

    assert_response :not_found
  end

  test "with one company, a new card opens at once" do
    organizations(:bosque).destroy!
    share = Share.create!(user: @mariano, text: "Hola")
    sign_in_as @mariano

    get share_url(share)

    assert_select "form[action='#{share_card_path(share)}'] input[name=organization_id][value=aldea]"
    assert_select "a.share-quiet", "Elegir yo la tarjeta"
  end

  test "while the assistant looks, the page says so and offers nothing" do
    share = Share.create!(user: @mariano, files: [ stored("nota_de_voz.opus") ], recommending_at: Time.current)
    sign_in_as @mariano

    get share_url(share)

    assert_select ".share-working b", "Transcribiendo y buscando las tarjetas más parecidas…"
    assert_select ".share-opt, .share-card, .share-always", 0
  end

  test "the assistant's cards show with their company and why, the first as the most alike, over the three ways out" do
    share = Share.create!(user: @mariano, text: "El techo", recommended: [ [
      { "topic_id" => topics(:shed).id, "reason" => "Habla del techo" }, { "topic_id" => topics(:papers).id, "reason" => "Tiene los presupuestos" } ] ])
    sign_in_as @mariano

    get share_url(share)

    assert_select ".share-heading", "Te recomiendo estas 2"
    assert_equal [ "El galpón", "Papeles" ], css_select(".share-card b").map(&:text)
    assert_select ".share-card", 2
    assert_select "form[action='#{share_card_path(share)}'] input[name=topic_id][value='#{topics(:shed).id}']"
    assert_select ".share-card:first-of-type .share-best", "Más parecida"
    assert_select ".share-best", 1
    assert_equal [ "Bosque SAS", "Aldea S.A." ], css_select(".share-org").map(&:text)
    assert_select ".share-card small", "Habla del techo"
    assert_select ".share-always form[action='#{share_recommendation_path(share)}'] .btn", "Otras 3"
    assert_select ".share-always a[href='#{share_topics_path(share)}']", "Buscar"
    assert_select ".share-always .share-new", "Crear una tarjeta nueva"
  end

  test "a later round shows only its own cards" do
    share = Share.create!(user: @mariano, text: "x", recommended: [ [ { "topic_id" => topics(:shed).id, "reason" => "a" } ], [ { "topic_id" => topics(:papers).id, "reason" => "b" } ] ])
    sign_in_as @mariano

    get share_url(share)

    assert_select ".share-heading", "Otra que se parece"
    assert_equal [ "Papeles" ], css_select(".share-card b").map(&:text)
    assert_select ".share-best", 0
  end

  test "when there are no more alike it says so, shows every card it recommended and stops offering more" do
    share = Share.create!(user: @mariano, text: "x", recommended: [ [ { "topic_id" => topics(:shed).id, "reason" => "a" } ], [] ])
    sign_in_as @mariano

    get share_url(share)

    assert_select ".share-note", "No hay más tarjetas que se parezcan."
    assert_select ".share-heading", "Todas las que te recomendé"
    assert_equal [ "El galpón" ], css_select(".share-card b").map(&:text)
    assert_select "form[action='#{share_recommendation_path(share)}']", 0
    assert_select ".share-always a[href='#{share_topics_path(share)}']"
  end

  test "when no card is alike at all it says so" do
    share = Share.create!(user: @mariano, text: "x", recommended: [ [] ])
    sign_in_as @mariano

    get share_url(share)

    assert_select ".share-note", "No encontré ninguna tarjeta que se parezca. Buscala vos o creá una nueva."
    assert_select ".share-card", 0
  end

  test "an audio that couldn't be transcribed says so, and the ways are still there" do
    share = Share.create!(user: @mariano, files: [ stored("nota_de_voz.opus") ], error: "untranscribed")
    sign_in_as @mariano

    get share_url(share)

    assert_select ".share-note", "No pude transcribir el audio. Elegí vos la tarjeta, o probá de nuevo en un rato."
    assert_select ".share-opt", 2
  end

  test "what an audio says shows under it once it was transcribed" do
    audio = stored("nota_de_voz.opus")
    audio.update!(metadata: audio.metadata.merge("transcript" => "Hay que cambiar seis chapas."))
    share = Share.create!(user: @mariano, files: [ audio ], recommended: [ [ { "topic_id" => topics(:shed).id, "reason" => "a" } ] ])
    sign_in_as @mariano

    get share_url(share)

    assert_select ".share-item details.transcript summary", "Lo que dice"
    assert_select ".share-item details.transcript p", "Hay que cambiar seis chapas."
  end
end
