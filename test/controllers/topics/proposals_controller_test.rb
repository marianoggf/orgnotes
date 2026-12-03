require "test_helper"

class Topics::ProposalsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    sign_in_as users(:mariano)
    @card = topics(:about)
  end

  test "Proponer makes the proposal, queues the assistant and opens it" do
    assert_enqueued_with(job: Assistant::ReplyJob) do
      post topic_proposal_url(@card)
    end

    assert @card.reload.proposal_copy
    assert_redirected_to topic_proposal_url(@card)
  end

  test "with a proposal waiting, Proponer opens it and asks for no other" do
    @card.propose(users(:mariano))

    assert_no_enqueued_jobs do
      assert_no_difference "Topic.count" do
        post topic_proposal_url(@card)
      end
    end
    assert_redirected_to topic_proposal_url(@card)
  end

  test "the proposal stands beside the card, its changes tinted and listed, with the field under it and its three buttons" do
    finished_proposal.update!(title: "Engorde")

    get topic_proposal_url(@card)

    assert_response :success
    assert_select ".proposal-now h2", "A qué se dedican"
    assert_select ".proposal-now .card-part", 2
    assert_select "#proposal_card h2.proposed", "Engorde"
    assert_select "#proposal_card .card-part", 2
    assert_select "#proposal_card .card-part.proposed", 0
    assert_select "form.instruction input[name=topic_id][value='#{@card.proposal_copy.id}']"
    assert_select "form.instruction textarea[placeholder='Pedile cambios a la propuesta']"
    assert_select ".instruction-bar[data-state='']"
    assert_select ".proposal-actions form[action='#{topic_proposal_path(@card)}'] button", "Descartar"
    assert_select ".proposal-actions form[action='#{topic_proposal_path(@card)}'] input[name=_method][value=patch] ~ button", "Aceptar"
    assert_select ".proposal-actions form[action='#{topic_proposal_path(@card)}'] button", "Aceptar y editar"
    assert_select ".proposal-actions input[name=edit][value=true]"
    assert_select "#proposal_card .proposal-changes-link[data-modal-id-param=changes-modal]", "Ver el cambio"
    assert_select "#proposal_card dialog#changes-modal .proposal-changes li[data-kind=title]" do
      assert_select "[data-side=before]", text: /Antes\s+A qué se dedican/
      assert_select "[data-side=after]", text: /Después\s+Engorde/
    end
    assert_select "turbo-cable-stream-source[signed-stream-name='#{Turbo::StreamsChannel.signed_stream_name([ users(:mariano), @card.proposal_copy ])}']"
  end

  test "opened while the assistant writes it, the bar says so" do
    @card.propose(users(:mariano))

    get topic_proposal_url(@card)

    assert_select ".instruction-bar[data-state=working]"
  end

  test "with no proposal, its page goes back to the card" do
    get topic_proposal_url(@card)

    assert_redirected_to topic_url(@card)
  end

  test "Aceptar saves the proposal into the card as one version and goes back to it" do
    finished_proposal.update!(title: "Engorde")

    patch topic_proposal_url(@card)

    assert_redirected_to topic_url(@card)
    assert_equal "Engorde", @card.reload.title
    assert_equal [ "A qué se dedican", "Engorde" ], @card.versions.map(&:title)
    assert_nil @card.proposal_copy

    follow_redirect!
    assert_select ".offer", 0
    get topic_url(@card)
    assert_select ".offer"
  end

  test "Aceptar y editar saves it into the card and opens the card's form, even with a draft left from before" do
    @card.edit_draft
    finished_proposal.update!(title: "Engorde")

    patch topic_proposal_url(@card), params: { edit: true }

    assert_equal "Engorde", @card.reload.title
    assert_redirected_to edit_topic_url(@card.draft_copy)
    assert_equal "Engorde", @card.draft_copy.title
  end

  test "with nothing changed yet, there's nothing to list" do
    finished_proposal

    get topic_proposal_url(@card)

    assert_select ".proposal-changes-link", 0
  end

  test "Descartar throws the proposal away and leaves the card as it was" do
    finished_proposal.update!(title: "Engorde")

    delete topic_proposal_url(@card)

    assert_redirected_to topic_url(@card)
    assert_equal "A qué se dedican", @card.reload.title
    assert_nil @card.proposal_copy
    assert_empty @card.versions
  end

  test "neither while the assistant is still writing it" do
    @card.propose(users(:mariano))

    patch topic_proposal_url(@card)
    assert_redirected_to topic_proposal_url(@card)
    delete topic_proposal_url(@card)
    assert_redirected_to topic_proposal_url(@card)

    assert @card.reload.proposal_copy
  end

  test "only a saved card has one" do
    post topic_proposal_url(topics(:new_draft))

    assert_response :not_found
  end

  private
    # The card's proposal, once the assistant is done with it.
    def finished_proposal
      instruction = @card.propose(users(:mariano))
      instruction.conversation.messages.create!(role: "assistant", text: "Listo.", content: [ { type: "text", text: "Listo." } ])
      @card.reload.proposal_copy
    end

  test "beside the avatar, a ? opens the frequent question on the assistant writing a card" do
    @card.propose(users(:mariano))

    get topic_proposal_url(@card)

    assert_select ".page-top .me > a.me-faq[href='#{faq_path(anchor: "assistant")}']"
  end
end
