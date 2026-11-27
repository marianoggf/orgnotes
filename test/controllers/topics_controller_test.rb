require "test_helper"

class TopicsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "a topic's page shows it in full, with the ones around it" do
    get topic_url(topics(:people))

    assert_response :success
    assert_select ".show h2", "Con quién hablar"
    assert_select ".show-top > .show-nav > .show-count", "2 de 3"
    assert_select ".show-top > .show-end form[action='#{organization_topics_path(organizations(:aldea))}'] button.show-edit[aria-label='Editar Con quién hablar']", "Editar"
    assert_select ".card .section-edit", 0
    assert_select "a.show-step[href='#{topic_path(topics(:about))}']"
    assert_select "a.show-step[href='#{topic_path(topics(:papers))}']"
    assert_select ".people li", 2
    assert_select ".ai-bar .ai-field[data-controller=microphone] textarea[placeholder='Preguntame sobre esta tarjeta']"
    assert_select ".ai input[name=open_topic_id][value='#{topics(:people).id}']"
    assert_select "turbo-cable-stream-source[signed-stream-name='#{Turbo::StreamsChannel.signed_stream_name([ users(:mariano), organizations(:aldea) ])}']"
  end

  test "every block type shows" do
    get topic_url(topics(:papers))

    assert_select ".card-todo li.done", "Pedir la copia"
    assert_select ".pic-open[aria-label='El acta firmada']"
  end

  test "a draft's page is its form" do
    get topic_url(topics(:new_draft))

    assert_redirected_to edit_topic_url(topics(:new_draft))
  end

  test "the form saves with a floppy disk named \"Guardar tarjeta\"" do
    get edit_topic_url(topics(:new_draft))

    assert_select "button.save-card[aria-label='Guardar tarjeta'][title='Guardar tarjeta'] svg.t-ico"
    assert_select "button.save-card", text: ""
  end

  test "the form has the field for instructions under the card, with its microphone, and an empty bar" do
    get edit_topic_url(topics(:new_draft))

    assert_select ".builder-col[data-controller=instruction] .builder + form.instruction .ai-field textarea[name=text][rows='1'][placeholder='Decime qué agregar o cambiar']"
    assert_select "form.instruction input[name=instructions][value=true]"
    assert_select "form.instruction .ai-field[data-controller=microphone] button.ai-field-mic[type=button][aria-label=Hablar]"
    assert_select ".instruction-bar[data-state='']"
  end

  test "adding a topic opens a draft, reusing an untouched one" do
    assert_no_difference "Topic.count" do
      post organization_topics_url(organizations(:aldea))
    end

    assert_redirected_to edit_topic_url(topics(:new_draft))
    follow_redirect!
    assert_select ".type-pick", Block::TYPES.size
    assert_select "a.back", "← Aldea S.A."
  end

  test "the pencil opens a copy of the topic" do
    assert_difference "Topic.count" do
      post organization_topics_url(organizations(:aldea)), params: { original_id: topics(:papers).id }
    end

    copy = Topic.last
    assert_redirected_to edit_topic_url(copy)
    follow_redirect!
    assert_select "input.card-name[value='Papeles']"
    assert_select "form.part", 2
    assert_select "a.back[href='#{organization_path(organizations(:aldea))}']", "← Aldea S.A."
  end

  test "a saved topic has no form" do
    get edit_topic_url(topics(:about))

    assert_redirected_to topic_url(topics(:about))
  end

  test "the draft's title saves as it's typed" do
    patch topic_url(topics(:new_draft)), params: { topic: { title: "Vacas" } }

    assert_response :no_content
    assert_equal "Vacas", topics(:new_draft).reload.title
  end

  test "a saved topic's title doesn't change outside its form" do
    patch topic_url(topics(:about)), params: { topic: { title: "Otro" } }

    assert_response :unprocessable_entity
    assert_equal "A qué se dedican", topics(:about).reload.title
  end

  test "saving a new draft goes back to the organization, with it last" do
    topics(:new_draft).update!(title: "Vacas")

    patch topic_url(topics(:new_draft)), params: { publish: true }

    assert_redirected_to organization_url(organizations(:aldea))
    follow_redirect!
    assert_select ".entry.card-new .entry-link", "Vacas"
  end

  test "saving a copy goes back to the topic" do
    copy = topics(:papers).edit_draft
    copy.update!(title: "Papeles al día")

    patch topic_url(copy), params: { publish: true }

    assert_redirected_to topic_url(topics(:papers))
    assert_equal "Papeles al día", topics(:papers).reload.title
  end

  test "saving an empty draft throws it away" do
    patch topic_url(topics(:new_draft)), params: { publish: true }

    assert_redirected_to organization_url(organizations(:aldea))
    assert_not Topic.exists?(topics(:new_draft).id)
  end

  test "dragging a topic saves its position" do
    patch topic_url(topics(:papers)), params: { position: 1 }

    assert_response :no_content
    assert_equal [ topics(:papers), topics(:about), topics(:people) ], organizations(:aldea).topics.saved.ordered.to_a
  end

  test "a card's page is a step deeper than its company, in its place among the others" do
    get topic_url(topics(:people))

    assert_select "body[data-depth='2'][data-order='1']"
    assert_select "section.card.slide-item", 1
  end

  test "a new card's form is as deep as a card, and editing one goes a step into it" do
    get edit_topic_url(topics(:new_draft))
    assert_select "body[data-depth='2']:not([data-order])"

    get edit_topic_url(topics(:people).edit_draft)
    assert_select "body[data-depth='3']:not([data-order])"
  end
end
