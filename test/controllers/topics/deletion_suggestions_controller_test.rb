require "test_helper"

class Topics::DeletionSuggestionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:mariano)
    Setting.current.update!(proposals: true)
    @card = topics(:people)
    @card.update_columns(deletion_suggestion: { reorganization_id: 1, verb: "merge", into: [ topics(:papers).id ] })
  end

  test "the card says where its parts went, with Eliminar tarjeta and ×" do
    get topic_url(@card)
    follow_redirect!

    assert_select ".deletion-suggestion strong", "El asistente la juntó en «Papeles»."
    assert_select ".deletion-suggestion strong a[href='#{topic_path(topics(:papers))}']", "«Papeles»"
    assert_select ".deletion-suggestion button[data-modal-id-param=delete-modal]", "Eliminar tarjeta"
    assert_select ".deletion-suggestion form[action='#{topic_deletion_suggestion_path(@card)}']"
  end

  test "a card it suggests deleting says why" do
    @card.update_columns(deletion_suggestion: { reorganization_id: 1, verb: "delete", why: "Está vacía." })

    get topic_url(@card)
    follow_redirect!

    assert_select ".deletion-suggestion strong", "El asistente sugiere eliminarla."
    assert_select ".deletion-suggestion .offer-text span", "Está vacía."
  end

  test "× puts the notice away, and the card stays" do
    delete topic_deletion_suggestion_url(@card)

    assert_redirected_to topic_url(@card)
    assert_nil @card.reload.deletion_suggestion
    assert_not @card.deleted?
  end
end
