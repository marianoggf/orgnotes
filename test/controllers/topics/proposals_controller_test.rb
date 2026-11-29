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

  test "the proposal stands beside the card, its changes tinted, with the field under it and Descartar and Aceptar" do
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
    assert_select ".proposal-actions form[action='#{topic_proposal_path(@card)}'] input[name=_method][value=patch] ~ button", "Aceptar propuesta"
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
end
