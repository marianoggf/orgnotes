# The assistant's proposal for a saved card, beside it: "Proponer" asks for it, Aceptar saves it into the card as one
# version (and "Aceptar y editar" then opens the card's form), and Descartar throws it away. None of them while the
# assistant is still writing it.
class Topics::ProposalsController < ApplicationController
  before_action :set_topic
  before_action :set_proposal, only: %i[ show update destroy ]
  before_action :wait_for_the_assistant, only: %i[ update destroy ]

  def show
    @conversation = @proposal.conversations.find_by(user: Current.user)
  end

  def create
    if (instruction = @topic.propose(Current.user))
      Assistant::ReplyJob.perform_later(instruction)
    end
    redirect_to topic_proposal_path(@topic)
  end

  def update
    @proposal.accept
    flash[:accepted] = true unless params[:edit]
    redirect_to params[:edit] ? edit_topic_path(@topic.edit_draft) : @topic
  end

  def destroy
    @proposal.destroy!
    redirect_to @topic, status: :see_other
  end

  private
    def set_topic
      @topic = Topic.saved.visible_to(Current.user).find(params[:topic_id])
    end

    def set_proposal
      @proposal = @topic.proposal_copy or redirect_to @topic
    end

    def wait_for_the_assistant
      redirect_to topic_proposal_path(@topic) if @proposal.busy?
    end
end
