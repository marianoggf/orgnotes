require "test_helper"

class Organizations::ReorganizationsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    sign_in_as users(:mariano)
    @aldea = organizations(:aldea)
  end

  test "Proponer makes it, queues the assistant with what was asked, and opens it" do
    assert_enqueued_with(job: Assistant::ReplyJob) do
      post organization_reorganization_url(@aldea), params: { instruction: "  juntá lo repetido  " }
    end

    reorganization = @aldea.reorganizations.pending.sole
    assert_equal users(:mariano), reorganization.user
    assert_equal "juntá lo repetido", reorganization.conversation.messages.sole.text
    assert_redirected_to organization_reorganization_url(@aldea)
  end

  test "with one waiting, Proponer opens it and asks for no other" do
    Organization::Reorganization.start(@aldea, users(:mariano))

    assert_no_enqueued_jobs do
      assert_no_difference "Organization::Reorganization.count" do
        post organization_reorganization_url(@aldea)
      end
    end
    assert_redirected_to organization_reorganization_url(@aldea)
  end

  test "someone else's waiting one isn't theirs: they get their own" do
    Organization::Reorganization.start(@aldea, users(:ana))

    assert_difference "Organization::Reorganization.count" do
      post organization_reorganization_url(@aldea)
    end
  end

  test "while the assistant looks, the page says so, locked, with the field and the foot" do
    reorganization = Organization::Reorganization.start(@aldea, users(:mariano)).conversation.reorganization

    get organization_reorganization_url(@aldea)

    assert_response :success
    assert_select "h1", "Ordenar Aldea S.A."
    assert_select ".reorganization-head .beta-badge", "Beta"
    assert_select ".reorganization-beta li", 5
    assert_select ".reorganization-beta li:first-child strong", "Usalo con moderación."
    assert_select ".reorganization-beta li:first-child", /sus PDF, sus Word y sus fotos, y eso gasta muchos tokens/
    assert_select ".reorganization-looking", "Miro las 3 tarjetas de la empresa…"
    assert_select ".instruction-bar[data-state=working]"
    assert_select "form.instruction input[name=reorganization_id][value='#{reorganization.id}']"
    assert_select "form.instruction textarea[placeholder='Pedile cambios a la propuesta']"
    assert_select ".reorganization-actions form[action='#{organization_reorganization_path(@aldea)}'] button", "Descartar todo"
    assert_select "turbo-cable-stream-source[signed-stream-name='#{Turbo::StreamsChannel.signed_stream_name([ users(:mariano), reorganization ])}']"
  end

  test "each change shows its verb, Sí and No, why, and the cards before and after, and the ones that move parts open beside them" do
    proposed

    get organization_reorganization_url(@aldea)

    assert_select ".reorganization-summary", "Dos cosas."
    assert_select ".reorganization-change", 2
    assert_select ".reorganization-change[data-verb=merge]" do
      assert_select ".change-verb", "Juntar"
      assert_select ".change-what", "«Papeles» + «Con quién hablar»"
      assert_select ".change-why", "Hablan de lo mismo."
      assert_select "input[type=checkbox][name='accepted[]'][value='0'][checked][form=reorganization-apply]"
      assert_equal %w[ Sí No ], css_select("[data-verb=merge] .change-toggle button").map(&:text)
      assert_equal [ "Papeles", "Con quién hablar" ], css_select("[data-verb=merge] .change-mini[data-side=before] .change-mini-title").map(&:text)
      assert_select ".change-mini[data-side=after] .change-mini-title", "Papeles y gente"
      assert_select ".change-mini[data-side=after] li em", /\ACristina Ferrari, Firma por la sociedad · Omar/
      assert_select ".change-note", "«Con quién hablar» queda vacía, con un aviso para que quien la creó decida si eliminarla."
      assert_select ".change-beside[data-modal-id-param=change-0]", "Ver al lado ›"
      assert_select "dialog#change-0 .change-beside-new h2", "Papeles y gente"
      assert_select "dialog#change-0 .change-from", "de «Con quién hablar»"
    end
    assert_select ".reorganization-change[data-verb=delete] .change-warn", /eliminás desde sus tres puntos/
    assert_select "form#reorganization-apply[action='#{organization_reorganization_path(@aldea)}'] button", "Aplicar 2 cambios"
  end

  test "suggesting to delete someone else's card says only they can" do
    topics(:papers).update!(creator: users(:ana))
    proposed

    get organization_reorganization_url(@aldea)

    assert_select ".reorganization-change[data-verb=delete] .change-warn", /La creó Ana, y solo quien creó una tarjeta puede eliminarla/
  end

  test "with none waiting, its page goes back to the company" do
    get organization_reorganization_url(@aldea)

    assert_redirected_to organization_url(@aldea)
  end

  test "Aplicar applies the changes left on Sí and says how many" do
    proposed

    patch organization_reorganization_url(@aldea), params: { accepted: [ "0" ] }

    assert_redirected_to organization_url(@aldea)
    assert_equal "Se aplicó 1 cambio.", flash[:notice]
    assert_equal "Papeles y gente", topics(:papers).reload.title
    assert_nil topics(:papers).deletion_suggestion
  end

  test "Aplicar with nothing on Sí stays on the proposal" do
    proposed

    patch organization_reorganization_url(@aldea)

    assert_redirected_to organization_reorganization_url(@aldea)
    assert @aldea.reorganizations.pending.exists?
  end

  test "while the assistant writes it, it can't be applied or thrown away" do
    Organization::Reorganization.start(@aldea, users(:mariano))

    patch organization_reorganization_url(@aldea), params: { accepted: [ "0" ] }
    assert_redirected_to organization_reorganization_url(@aldea)
    delete organization_reorganization_url(@aldea)
    assert_redirected_to organization_reorganization_url(@aldea)
    assert @aldea.reorganizations.pending.exists?
  end

  test "Descartar todo throws it away, with its conversation" do
    proposed

    assert_difference [ "Organization::Reorganization.count", "Assistant::Conversation.count" ], -1 do
      delete organization_reorganization_url(@aldea)
    end
    assert_redirected_to organization_url(@aldea)
  end

  private
    def proposed
      reorganization = Organization::Reorganization.create!(organization: @aldea, user: users(:mariano))
      reorganization.create_conversation!(user: users(:mariano), organization: @aldea).messages.create!(role: "assistant", content: [], text: "Listo.")
      papers, people = topics(:papers, :people)
      reorganization.propose("Dos cosas.", [
        { "verb" => "merge", "what" => "«Papeles» + «Con quién hablar»", "why" => "Hablan de lo mismo.",
          "cards" => [ { "topic_id" => papers.id.to_s, "title" => "Papeles y gente",
            "blocks" => [ { "block_id" => blocks(:papers_todo).id.to_s }, { "block_id" => blocks(:papers_picture).id.to_s }, { "block_id" => blocks(:people_list).id.to_s } ] },
            { "topic_id" => people.id.to_s, "blocks" => [] } ] },
        { "verb" => "delete", "what" => "«Papeles»", "why" => "Repetida.", "topic_id" => papers.id.to_s }
      ])
      reorganization
    end
end
