require "test_helper"
require "turbo/broadcastable/test_helper"

class TopicsControllerTest < ActionDispatch::IntegrationTest
  include Turbo::Broadcastable::TestHelper

  include ActiveJob::TestHelper

  setup { sign_in_as users(:mariano) }

  test "a card opens on its form, on its draft, made the first time and reused after, and opening it saves nothing" do
    card = topics(:people)

    assert_difference -> { Topic.count } => 1, -> { Topic::Version.count } => 0, -> { Topic::Activity.count } => 0 do
      get topic_url(card)
    end
    draft = card.reload.draft_copy
    assert_redirected_to edit_topic_url(draft)
    follow_redirect!
    assert_response :success
    assert_select "input.card-name[value='Con quién hablar']"
    assert_select "a.back[href='#{organization_path(organizations(:aldea))}']", "← Aldea S.A."
    assert_select "title", /\ACon quién hablar · Aldea S.A./
    assert_select ".card-edit, .show-edit, .show-head", 0

    assert_no_difference "Topic.count" do
      get topic_url(card)
    end
    assert_redirected_to edit_topic_url(draft)
  end

  test "a card's form has no assistant widget: its field under the card is the assistant there" do
    get edit_topic_url(topics(:people).edit_draft)

    assert_select ".ai-bar", 0
    assert_select "form.instruction textarea[name=text]"
  end

  test "a published card's three dots share it on WhatsApp: the card as text, its link last, in a new tab" do
    get edit_topic_url(topics(:papers).edit_draft)

    text = "*Papeles*\n\n☐ Firmar el acta\n☑ Pedir la copia\n\n#{topic_url(topics(:papers))}"
    assert_select ".card-menu [role=menu] a.show-whatsapp[role=menuitem][target=_blank][rel=noopener][href=?]",
      "https://wa.me/?text=#{ERB::Util.url_encode(text)}", "Compartir por WhatsApp"
    assert_select "a.show-whatsapp svg.whatsapp-mark"
  end

  test "an unpublished card isn't shared on WhatsApp" do
    get edit_topic_url(topics(:idea).edit_draft)

    assert_response :success
    assert_select ".show-whatsapp", 0
  end

  test "a card with versions has a clock, and Ver historial first in its three dots, opening its history with the one before its own picked" do
    draft = topics(:people).edit_draft
    draft.update!(title: "Con quién")
    draft.save_card
    before, now = topics(:people).versions

    get edit_topic_url(draft)

    assert_select ".page-top #card_menu > button.card-more[data-modal-id-param=versions-modal][aria-label=Historial]"
    assert_select ".page-top .card-menu [role=menu] > button.show-history:first-child[role=menuitem][data-modal-id-param=versions-modal]", "Ver historial"
    assert_select "#versions-modal .version-row", 2
    assert_select "#versions-modal .version-row[aria-pressed=true] .version-title", "Con quién hablar"
    assert_select "#versions-modal .version-row .version-now", "Actual"
    assert_select "#versions-modal .version-pane:not([hidden]) h3", "Con quién hablar"
    assert_select "#versions-modal .version-pane[hidden][data-url='#{version_path(now)}'] h3", "Con quién"
    assert_select "#versions-modal form[action='#{version_path(before)}'] button", "Volver a esta versión"
  end

  test "each version in the history has who saved it after its time, and one from before has nobody" do
    card = topics(:people)
    Current.set(user: users(:ana)) do
      draft = card.edit_draft
      draft.update!(title: "Con quién")
      draft.save_card
    end

    get edit_topic_url(card.draft_copy)

    assert_select "#versions-modal .version-row", 2 do |rows|
      assert_select rows.first, ".version-when + .version-by", "Ana"
      assert_select rows.last, ".version-by", 0
    end
  end

  test "a version a reorganization saved says so after who applied it" do
    reorganization = Organization::Reorganization.create!(organization: organizations(:aldea), user: users(:mariano))
    reorganization.propose("x", [ { "verb" => "rename", "what" => "x", "why" => "y", "cards" => [ { "topic_id" => topics(:people).id.to_s, "title" => "Gente" } ] } ])
    reorganization.apply([ 0 ])

    get edit_topic_url(topics(:people).edit_draft)

    assert_select "#versions-modal .version-row", 2 do |rows|
      assert_select rows.first, ".version-by", "Mariano Reorganización"
      assert_select rows.first, ".version-by .version-tag", "Reorganización"
      assert_select rows.last, ".version-tag", 0
    end
  end

  test "a card with no versions has no history" do
    get edit_topic_url(topics(:people).edit_draft)

    assert_select ".page-top button.card-more[data-modal-id-param=versions-modal]", 0
    assert_select ".show-history", 0
    assert_select "#versions-modal", 0
  end

  test "a picture on the form opens big in its modal" do
    get edit_topic_url(topics(:papers).edit_draft)

    assert_select "dialog#picture-modal img.pic-big[data-modal-target=picture]"
  end

  test "a draft's page is its form" do
    get topic_url(topics(:new_draft))

    assert_redirected_to edit_topic_url(topics(:new_draft))
  end

  test "a new card's three dots have only \"Eliminar tarjeta\", which asks first, until its first save makes the card" do
    get edit_topic_url(topics(:new_draft))

    assert_select "#card_menu:not([data-card-path]) .card-menu[data-controller=menu]" do
      assert_select "button.card-more[aria-haspopup=menu][aria-label='Más opciones'] svg.t-ico"
      assert_select "[role=menu][hidden] > *", 1
      assert_select "[role=menu][hidden] button[role=menuitem][data-modal-id-param=delete-modal]", text: "Eliminar tarjeta"
    end
    assert_select "#animation-modal", 0
    assert_select "dialog#delete-modal" do
      assert_select ".modal-body p", "“Sin título” se elimina con todas sus versiones. ¿Estás seguro?"
      assert_select ".modal-foot button[data-action='modal#close']", "Cancelar"
      assert_select ".modal-foot form[action='#{topic_path(topics(:new_draft))}'] input[name=_method][value=delete]"
      assert_select ".modal-foot button.danger", "Eliminar"
    end
  end

  test "deleting from the form takes the card away from everyone, and its draft for good, but keeps the card and its versions" do
    draft = topics(:papers).edit_draft
    draft.update!(title: "Papeles al día")
    draft.save_card

    assert_difference -> { Topic.count } => -1, -> { Topic::Version.count } => 0 do
      delete topic_url(draft)
    end
    assert_redirected_to organization_url(organizations(:aldea))
    assert topics(:papers).reload.deleted?
    follow_redirect!
    assert_select "p.toast", text: I18n.t("topics.destroy.deleted")

    get topic_url(topics(:papers))
    assert_response :not_found
    get organization_url(organizations(:aldea))
    assert_select ".entry", text: /Papeles/, count: 0
    assert_no_difference "Topic.count" do
      post organization_topics_url(organizations(:aldea)), params: { original_id: topics(:papers).id }
    end
    assert_response :not_found
    post topic_proposal_url(topics(:papers))
    assert_response :not_found

    sign_in_as users(:ana)
    get topic_url(topics(:papers))
    assert_response :not_found
  end

  test "while the proposals are off, a card offers none, nor leads to one waiting, nor shows what a reorganization left on it" do
    card = topics(:people)
    card.propose(users(:mariano))
    card.update_columns(deletion_suggestion: { reorganization_id: 1, verb: "delete", why: "Repetida." })

    get edit_topic_url(card.edit_draft)

    assert_select ".show-propose", 0
    assert_select ".deletion-suggestion", 0
    assert_select ".page-top .card-menu [role=menu] > *", 3
  end

  test "a card's three dots have \"Proponer mejoras\", \"Hacer un video\", \"Compartir por WhatsApp\" and \"Eliminar tarjeta\", which asks first" do
    Setting.current.update!(proposals: true)
    draft = topics(:people).edit_draft

    get edit_topic_url(draft)

    assert_select "#card_menu[data-card-path='#{topic_path(topics(:people))}']"
    assert_select ".page-top .card-menu[data-controller=menu]" do
      assert_select "button.card-more[aria-haspopup=menu][aria-label='Más opciones']"
      assert_select "[role=menu][hidden] > *", 4, "Ver historial only once there are versions"
      assert_select "[role=menu][hidden] > form:first-child[action='#{topic_proposal_path(topics(:people))}'] button.show-propose", "Proponer mejoras"
      assert_select "[role=menu][hidden] > form + button[role=menuitem][data-modal-id-param=animation-modal]", text: "Hacer un videoBeta"
      assert_select "[role=menu][hidden] > button + a.show-whatsapp + button.danger[data-modal-id-param=delete-modal]", text: "Eliminar tarjeta"
    end
    assert_select "dialog#animation-modal"
    assert_select "turbo-cable-stream-source[signed-stream-name='#{Turbo::StreamsChannel.signed_stream_name([ users(:mariano), topics(:people), :animation ])}']"
    assert_select "dialog#delete-modal .modal-body p", "“Con quién hablar” se elimina con todas sus versiones. ¿Estás seguro?"
  end

  test "what a reorganization left on a card shows over its form, while the proposals are on" do
    Setting.current.update!(proposals: true)
    topics(:people).update_columns(deletion_suggestion: { reorganization_id: 1, verb: "delete", why: "Repetida." })

    get edit_topic_url(topics(:people).edit_draft)

    assert_select ".deletion-suggestion + .builder-col"
  end

  test "someone else's card still has \"Eliminar tarjeta\", whose modal says only its creator may, and deleting it is refused" do
    topics(:people).update!(creator: users(:ana))

    get edit_topic_url(topics(:people).edit_draft)

    assert_select "[role=menu] button[role=menuitem][data-modal-id-param=delete-modal]", text: "Eliminar tarjeta"
    assert_select "dialog#delete-modal" do
      assert_select ".modal-body p", "Solo quien creó una tarjeta puede eliminarla, y “Con quién hablar” la creó #{users(:ana).name}."
      assert_select ".modal-foot button[data-action='modal#close']", "Entendido"
      assert_select "form", 0
    end

    delete topic_url(topics(:people))
    assert_response :forbidden
    delete topic_url(topics(:people).edit_draft)
    assert_response :forbidden
    assert_not topics(:people).reload.deleted?
  end

  test "deleting a new card's form never saved into a card takes only its draft" do
    assert_difference "Topic.count", -1 do
      delete topic_url(topics(:new_draft))
    end
    assert_not Topic.exists?(topics(:new_draft).id)
  end

  test "the form's top row has undo and redo, asleep until there's a version to go back to" do
    get edit_topic_url(topics(:new_draft))

    assert_select ".company[data-controller~=save-card][data-action~='sortable:moved->save-card#edited'][data-action~='turbo:submit-start->save-card#edited']"

    assert_select ".page-top #card_history[data-saved='0']" do
      assert_select ".saved-at", count: 0
      assert_select "form[action='#{topic_undo_path(topics(:new_draft))}'] button[disabled][aria-label=Deshacer]"
      assert_select "form[action='#{topic_redo_path(topics(:new_draft))}'] button[disabled][aria-label=Rehacer]"
      assert_select "form[action='#{topic_versions_path(topics(:new_draft))}']", 0
    end
  end

  test "the form says when the card was saved, and undo wakes once there's a version before" do
    draft = topics(:papers).edit_draft
    draft.update!(title: "Papeles al día")
    draft.save_card

    get edit_topic_url(draft)

    assert_select "#card_history[data-saved='2'] .saved-at", /\AGuardada \d\d:\d\d\z/
    assert_select "form[action='#{topic_undo_path(draft)}'] button:not([disabled])"
    assert_select "form[action='#{topic_redo_path(draft)}'] button[disabled]"
  end

  test "the form has the field for instructions under the card, with its microphone, no question and an empty bar" do
    get edit_topic_url(topics(:new_draft))

    assert_select ".builder-col[data-controller~=instruction] .builder + form.instruction .ai-field textarea[name=text][rows='1'][placeholder='Decime qué agregar o cambiar']"
    assert_select "form.instruction input[name=topic_id][value='#{topics(:new_draft).id}']"
    assert_select "form.instruction .ai-field[data-controller=microphone] button.ai-field-mic[type=button][aria-label=Hablar]"
    assert_select "form.instruction .ai-field button.ai-field-mic + button.ai-field-send[type=submit][aria-label=Enviar]"
    assert_select "form.instruction .ai-field button.ai-field-stop[type=button][aria-label=Interrumpir][data-action='instruction#interrupt']"
    assert_select ".builder-col[data-action*='keydown.esc@document->instruction#interrupt']"
    assert_select ".instruction-bar[data-state='']"
    assert_select "form.instruction #instruction_question[data-instruction-target=question]" do
      assert_select ".ask", count: 0
    end
    assert_select ".builder-col[data-instruction-placeholder-value='Decime qué agregar o cambiar'][data-instruction-answer-value='Respondele acá']"
  end

  test "the field takes pictures and PDFs: dragged over the page, pasted or picked with the clip" do
    get edit_topic_url(topics(:new_draft))

    assert_select ".builder-col[data-controller~=attachments][data-action*='drop@document->attachments#drop'][data-action*='instruction:cleared->attachments#clear']"
    assert_select ".builder-col > .attach-veil"
    assert_select "form.instruction .ai-field .attach-main .attach-list[data-attachments-target=list] + textarea[data-action*='paste->attachments#paste']"
    assert_select "form.instruction .ai-field .attach-drop b", "Soltá acá para el asistente"
    assert_select "form.instruction .ai-field button.ai-field-attach[type=button][aria-label='Adjuntar fotos o PDF'][data-action='attachments#pick']"
    assert_select "form.instruction input[type=file][name='files[]'][multiple][accept*='application/pdf'][accept*='image/png']"
  end

  test "under the field, thumbs for the assistant open a card to say more, closed at first" do
    get edit_topic_url(topics(:new_draft))

    assert_select ".builder-col .instruction-bar + form#assistant_feedback.feedback[data-controller=feedback][action='/assistant/feedbacks']" do
      assert_select "input[type=hidden][name=topic_id][value='#{topics(:new_draft).id}']"
      assert_select "input[type=hidden][name=vote][data-feedback-target=vote]"
      assert_select ".feedback-q", "¿Te sirvió el asistente?"
      assert_select "button.feedback-vote[type=button][aria-pressed=false][data-feedback-vote-param=up][aria-label='Me sirvió']"
      assert_select "button.feedback-vote[type=button][aria-pressed=false][data-feedback-vote-param=down][aria-label='No me sirvió']"
      assert_select ".feedback-card[hidden] textarea.feedback-text[name=comment]"
      assert_select ".feedback-card button.btn.primary[type=submit]", "Enviar"
    end
    assert_select ".feedback[data-feedback-down-value='¿Qué esperabas que hiciera?'][data-feedback-up-value='¿Qué te gustó?']"
  end

  test "opened while the assistant works or asks, the form says so" do
    conversation = assistant_conversations(:on_draft)
    conversation.messages.create!(role: "user", content: [ { type: "text", text: "Algo" } ], text: "Algo")

    get edit_topic_url(topics(:new_draft))
    assert_select ".instruction-bar[data-state=working] em", "Trabajo en la tarjeta…"
    assert_select ".builder-col[data-instruction-state-url-value='#{topic_instruction_path(topics(:new_draft))}']"

    conversation.messages.create!(role: "assistant", text: "¿Qué?", content: [ { type: "tool_use", id: "t1", name: "ask", input: { question: "¿Qué?" } } ])

    get edit_topic_url(topics(:new_draft))
    assert_select "#instruction_question .ask[data-asking=true] .ask-text", "¿Qué?"
    assert_select ".instruction-bar[data-state='']"
  end

  test "adding a topic opens a draft, reusing an untouched one" do
    assert_no_difference "Topic.count" do
      post organization_topics_url(organizations(:aldea))
    end

    assert_redirected_to edit_topic_url(topics(:new_draft))
    follow_redirect!
    assert_select ".insert-menu[hidden] .type-pick", Block::TYPES.size
    assert_select ".part-insert-last .part-insert-btn[aria-label=?]", "Agregar una parte"
    assert_select "a.back", "← Aldea S.A."
  end

  test "someone else's new card is theirs alone: adding one opens your own draft, and theirs isn't there" do
    sign_in_as users(:ana)

    assert_difference "Topic.count" do
      post organization_topics_url(organizations(:aldea))
    end
    assert_equal users(:ana), Topic.last.creator

    get edit_topic_url(topics(:new_draft))
    assert_response :not_found
  end

  test "a new card's form has Publicar once it's saved, and the form of a published one doesn't" do
    get edit_topic_url(topics(:new_draft))
    assert_select "#card_publication button", 0

    topics(:new_draft).update!(title: "Vacas")
    topics(:new_draft).save_card
    get edit_topic_url(topics(:new_draft))
    assert_select "#card_publication .publish-split" do
      assert_select "form[action='#{topic_publication_path(topics(:new_draft))}'] + #publish_tip[role=tooltip]", /solo vos la ves/
      assert_select "button.publish[aria-describedby=publish_tip]", "Publicar"
      assert_select ".publish-help", 0
    end
    assert_select "#card_history .saved-at", /\AGuardada \d\d:\d\d · Borrador\z/

    get edit_topic_url(topics(:papers).edit_draft)
    assert_select "#card_publication button", 0
  end

  test "a button the widget offers opens a copy of the topic" do
    assert_difference "Topic.count" do
      post organization_topics_url(organizations(:aldea)), params: { original_id: topics(:papers).id }
    end

    copy = Topic.last
    assert_redirected_to edit_topic_url(copy)
    follow_redirect!
    assert_select "input.card-name[value='Papeles']"
    assert_select "form.part", 2
  end

  test "from a button the widget offers, the form opens with the instruction in its field, once, to send" do
    post organization_topics_url(organizations(:aldea)), params: { original_id: topics(:papers).id, instruction: " Agregá que el CUIT cambió " }
    follow_redirect!

    assert_select "form.instruction textarea[name=text][autofocus]", "Agregá que el CUIT cambió"
    assert_equal 0, assistant_conversations(:on_draft).messages.count

    get edit_topic_url(Topic.last)
    assert_select "form.instruction textarea[name=text]:not([autofocus])", ""
  end

  test "from a button the widget offers, the files it carries wait in the form's field, once, and one it didn't give stays out" do
    blob = ActiveStorage::Blob.create_and_upload!(io: file_fixture("acta.pdf").open, filename: "acta.pdf", content_type: "application/pdf")
    post organization_topics_url(organizations(:aldea)), params: { original_id: topics(:papers).id, instruction: "Poné este documento en la tarjeta",
      file_ids: [ blob.signed_id(purpose: :offered_file), blob.signed_id, "otro" ] }
    follow_redirect!

    assert_select "form.instruction .attach-list .attach-item[data-offered]", 1 do
      assert_select ".attach-name", "acta.pdf"
      assert_select ".attach-thumb em", "PDF"
      assert_select ".attach-x[title='Quitar acta.pdf']"
      assert_equal [ blob ], Assistant::Message.offered_files(css_select("input[name='file_ids[]']").map { |input| input["value"] })
    end

    get edit_topic_url(Topic.last)
    assert_select ".attach-item[data-offered]", 0
  end

  test "a new card from the widget opens with its instruction too" do
    post organization_topics_url(organizations(:aldea)), params: { instruction: "Anotá que compramos un tractor" }

    assert_redirected_to edit_topic_url(topics(:new_draft))
    follow_redirect!
    assert_select "form.instruction textarea[name=text]", "Anotá que compramos un tractor"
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

  test "the form has the card's kind in a pill above the title, opening the kinds with its own checked" do
    get edit_topic_url(topics(:new_draft))

    assert_select ".builder #topic_kind + #topic_title"
    assert_select "#topic_kind button.kind-button[aria-expanded=false][data-menu-target=button]", text: /General/
    assert_select "#topic_kind .kind-menu[hidden] form[action='#{topic_path(topics(:new_draft))}'] button.kind-option", 3
    assert_select "#topic_kind .kind-option[aria-checked=true]", text: /\AGeneral/
  end

  test "each kind in the form's menu says what goes in it, and the pill, the one picked, doesn't" do
    get edit_topic_url(topics(:new_draft))

    assert_select "#topic_kind .kind-button .kind-tip", 0
    assert_select "#topic_kind .kind-option[aria-describedby='kind_#{kinds(:staff).id}_tip'] > .kind-tip#kind_#{kinds(:staff).id}_tip",
      "Quienes trabajan en la empresa."
    assert_select "#topic_kind .kind-option > .kind-tip", Kind.count
  end

  test "a kind picked on the form is saved into the draft, and the pill comes back redrawn" do
    patch topic_url(topics(:new_draft)), params: { topic: { kind_id: kinds(:staff).id } }, as: :turbo_stream

    assert_equal kinds(:staff), topics(:new_draft).reload.kind
    assert_select "turbo-stream[action=replace][target=topic_kind] .kind-button", text: /Personal de empresa/
  end

  test "the title and the kind show on the others' forms open on the card" do
    draft = topics(:new_draft)

    streams = capture_turbo_stream_broadcasts([ draft, :editors ]) do
      patch topic_url(draft), params: { topic: { title: "Vacas" } }
      patch topic_url(draft), params: { topic: { kind_id: kinds(:staff).id } }, as: :turbo_stream
    end

    assert_equal %w[ topic_title topic_kind ], streams.map { |stream| stream["target"] }
    assert_equal "Vacas", streams.first.at_css("template input.card-name")["value"]
  end

  test "the form listens to the card's own stream, and says who's in and who's writing" do
    get edit_topic_url(topics(:new_draft))

    assert_select "turbo-cable-stream-source[signed-stream-name=?]", Turbo::StreamsChannel.signed_stream_name([ topics(:new_draft), :editors ])
    assert_select ".company[data-controller~=live][data-live-topic-value='#{topics(:new_draft).id}'][data-live-typing-value='Escribiendo: %{name}']"
    assert_select ".page-top .editors[data-live-target=editors] + #card_history"
  end

  test "a saved topic's kind doesn't change outside its form" do
    patch topic_url(topics(:about)), params: { topic: { kind_id: kinds(:staff).id } }

    assert_response :unprocessable_entity
    assert_equal kinds(:general), topics(:about).reload.kind
  end

  test "a saved topic's title doesn't change outside its form" do
    patch topic_url(topics(:about)), params: { topic: { title: "Otro" } }

    assert_response :unprocessable_entity
    assert_equal "A qué se dedican", topics(:about).reload.title
  end

  test "a proposal has no form or page of its own: it opens beside its card" do
    topics(:papers).propose(users(:mariano))
    proposal = topics(:papers).proposal_copy

    get topic_url(proposal)
    follow_redirect!

    assert_redirected_to topic_proposal_url(topics(:papers))
  end

  test "while a proposal waits, the three dots lead back to it" do
    Setting.current.update!(proposals: true)
    topics(:papers).propose(users(:mariano))

    get edit_topic_url(topics(:papers).edit_draft)

    assert_select ".card-menu a.me-item[href='#{topic_proposal_path(topics(:papers))}']", /Ver la propuesta/
    assert_select "dialog.offer", 0
  end

  test "a card with nothing in it isn't offered a proposal" do
    Setting.current.update!(proposals: true)
    topics(:papers).blocks.destroy_all

    get edit_topic_url(topics(:papers).edit_draft)

    assert_select ".card-menu .show-propose", 0
  end

  test "dragging a topic saves its position" do
    patch topic_url(topics(:papers)), params: { position: 1 }

    assert_response :no_content
    assert_equal [ topics(:papers), topics(:about), topics(:people) ], organizations(:aldea).topics.saved.ordered.to_a
  end

  test "a card's form is a step deeper than its company, a new card's as well" do
    get edit_topic_url(topics(:new_draft))
    assert_select "body[data-depth='2']"

    get edit_topic_url(topics(:people).edit_draft)
    assert_select "body[data-depth='2']"
  end

  test "an unpublished card's form says so, with Publicar for its creator, and a published one has neither" do
    get edit_topic_url(topics(:idea).edit_draft)

    assert_select "#card_history .saved-at .unpublished", "Borrador"
    assert_select "#card_publication button.add-card.publish", "Publicar"

    get edit_topic_url(topics(:shed).edit_draft)

    assert_select ".unpublished", 0
    assert_select "button.publish", 0
  end

  test "someone else's unpublished card isn't there, nor is a copy of it to edit" do
    get topic_url(topics(:others_idea))
    assert_response :not_found

    assert_no_difference "Topic.count" do
      post organization_topics_url(organizations(:bosque)), params: { original_id: topics(:others_idea).id }
    end
    assert_response :not_found

    get edit_topic_url(topics(:others_idea).edit_draft)
    assert_response :not_found
  end

  test "only the home page has a ? beside the avatar: not a card, nor its form" do
    get topic_url(topics(:people))
    follow_redirect!
    assert_select ".me-faq", 0

    get edit_topic_url(topics(:new_draft))
    assert_select ".me-faq", 0
  end

  test "opening a card counts a visit in PostHog, with only its company's and its own number" do
    sign_in_as users(:mariano)
    topic = topics(:about)

    freeze_time do
      assert_enqueued_with(job: PageViewJob, args: [ users(:mariano), "topic", { organization_id: topic.organization_id, topic_id: topic.id, at: Time.current } ]) { get topic_url(topic) }
    end
  end

  test "Turbo asking for a card ahead of a click is not a visit" do
    sign_in_as users(:mariano)

    assert_no_enqueued_jobs(only: PageViewJob) { get topic_url(topics(:about)), headers: { "X-Sec-Purpose" => "prefetch" } }
  end
end
