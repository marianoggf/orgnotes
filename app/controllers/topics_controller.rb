class TopicsController < ApplicationController
  before_action :set_topic, only: %i[ show edit update destroy ]

  # "+ Agregar tarjeta" and the pencil: a draft to fill in, new or a copy of the topic to edit. From a button the
  # widget offers, the instruction it carries waits in the form's field for the user to send (cut short, since the
  # flash goes in the session's cookie), and so do the files it carries, kept by id.
  def create
    organization = Organization.find_by!(slug: params[:organization_id])
    draft = params[:original_id] ? organization.topics.saved.visible_to(Current.user).find(params[:original_id]).edit_draft : organization.new_draft(Current.user)
    flash[:instruction] = params[:instruction].to_s.strip.first(1_000) if params[:instruction].present?
    files = Assistant::Message.offered_files(params[:file_ids])
    flash[:file_ids] = files.map(&:id) if files.any?
    redirect_to edit_topic_path(draft)
  end

  # A card always opens on its form (decision 128), on its draft, made or reused here, as the pencil did. Just
  # looking leaves nothing: a draft that isn't changed is never saved into the card. What the request before left for
  # the card (Publicada, a proposal just accepted) is kept for the form.
  def show
    return redirect_to edit_topic_path(@topic) if @topic.draft?

    record_page_view "topic", organization: @topic.organization, topic: @topic
    flash.keep
    redirect_to edit_topic_path(@topic.edit_draft)
  end

  def edit
    return redirect_to @topic unless @topic.draft?
    return redirect_to topic_proposal_path(@topic.original) if @topic.proposal?

    @conversation = @topic.conversations.find_by(user: Current.user)
    # Opened for what a phone shared (Shares::CardsController): its files wait in the field, with what to do written.
    share = Current.user.shares.find_by(id: flash[:share_id]) if flash[:share_id]
    @offered_files = share ? share.blobs : ActiveStorage::Blob.where(id: Array(flash[:file_ids])).order(:id)
    @instruction = share ? share.instruction(new_card: @topic.original.nil?) : flash[:instruction]
  end

  # Three things: a new position (dragging it in the organization's list), the draft's title as it's typed, or the
  # draft's kind picked from its pill, which comes back redrawn. The title and the kind show on the others' forms open
  # on the card too (decision 129).
  def update
    if params[:position]
      @topic.move_to(params[:position]) unless @topic.draft?
      head :no_content
    elsif @topic.draft? && params.dig(:topic, :kind_id)
      @topic.update!(params.expect(topic: [ :kind_id ]))
      @topic.show_editors(:replace, target: "topic_kind", partial: "topics/kind", locals: { topic: @topic })
      render turbo_stream: turbo_stream.replace("topic_kind", partial: "topics/kind", locals: { topic: @topic })
    elsif @topic.draft?
      @topic.update!(params.expect(topic: [ :title ]))
      @topic.show_editors(:replace, target: "topic_title", partial: "topics/title", locals: { topic: @topic })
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
end
