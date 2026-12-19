# The card a share goes to. New is the list of companies, to say which one a new card is for. Create opens the card's
# form, as the pencil or "+ Agregar tarjeta" would (TopicsController#create): on the draft of the card picked, or on
# a new one in the company picked. The share goes along for one request, so the form opens with its files waiting in
# the assistant's field and what to do with them already written, for the user to send. Nothing is on the card yet.
class Shares::CardsController < ApplicationController
  before_action { @share = Current.user.shares.find(params[:share_id]) }

  def new
    @organizations = Organization.alphabetically.with_attached_logo
  end

  def create
    draft = if params[:topic_id].present?
      Topic.saved.visible_to(Current.user).find(params[:topic_id]).edit_draft
    else
      Organization.find_by!(slug: params[:organization_id]).new_draft(Current.user)
    end
    flash[:share_id] = @share.id
    redirect_to edit_topic_path(draft), status: :see_other
  end
end
