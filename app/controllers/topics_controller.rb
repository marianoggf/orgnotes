class TopicsController < ApplicationController
  before_action :set_topic, only: %i[ show edit update destroy ]

  # "+ Agregar tarjeta" and the pencil: a draft to fill in, new or a copy of the topic to edit. From a button the
  # widget offers, the instruction it carries waits in the form's field for the user to send (cut short, since the
  # flash goes in the session's cookie).
  def create
    organization = Organization.find_by!(slug: params[:organization_id])
    draft = params[:original_id] ? organization.topics.saved.visible_to(Current.user).find(params[:original_id]).edit_draft : organization.new_draft(Current.user)
    flash[:instruction] = params[:instruction].to_s.strip.first(1_000) if params[:instruction].present?
    redirect_to edit_topic_path(draft)
  end

  def show
    return redirect_to edit_topic_path(@topic) if @topic.draft?

    @organization = @topic.organization
    @proposal = @topic.proposal_copy
    record_page_view "topic", organization: @organization, topic: @topic
  end

  def edit
    return redirect_to @topic unless @topic.draft?
    return redirect_to topic_proposal_path(@topic.original) if @topic.proposal?

    @conversation = @topic.conversations.find_by(user: Current.user)
  end

  # Four things: a new position (dragging it in the organization's list), "Guardar y ver completo" (publish), the draft's
  # title as it's typed, or the draft's kind picked from its pill, which comes back redrawn.
  def update
    if params[:position]
      @topic.move_to(params[:position]) unless @topic.draft?
      head :no_content
    elsif params[:publish]
      publish
    elsif @topic.draft? && params.dig(:topic, :kind_id)
      @topic.update!(params.expect(topic: [ :kind_id ]))
      render turbo_stream: turbo_stream.replace("topic_kind", partial: "topics/kind", locals: { topic: @topic })
    elsif @topic.draft?
      @topic.update!(params.expect(topic: [ :title ]))
      head :no_content
    else
      head :unprocessable_entity
    end
  end

  # "Eliminar tarjeta", from its page or its form: the card is gone for everyone, though kept for Mariano to bring back
  # (decision 86). Only whoever created it may; anyone else's press only explains why, in the modal, so here it's refused.
  def destroy
    return head :forbidden unless @topic.deletable_by?(Current.user)

    @topic.soft_delete
    redirect_to @topic.organization, status: :see_other, notice: t(".deleted")
  end

  private
    # Someone else's unpublished card, or a draft of one, isn't there for anyone but its creator, and a deleted card isn't
    # there for anyone.
    def set_topic
      @topic = Topic.find(params[:id])
      raise ActiveRecord::RecordNotFound unless @topic.visible_to?(Current.user)
    end

    def publish
      if topic = @topic.publish
        flash[:fresh] = topic.id
        redirect_to topic
      else
        redirect_to @topic.organization
      end
    end
end
