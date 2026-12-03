# "Publicar", for the creator of an unpublished card only: from then on everyone sees it. From the card's page it's the
# card; from its form it's the draft, which is saved into the card one last time first, as "Guardar y ver completo" does.
class Topics::PublicationsController < ApplicationController
  def create
    topic = Topic.find(params[:topic_id])
    card = Topic.saved.not_deleted.where(creator: Current.user, published: false).find(topic.draft? ? topic.original_id : topic.id)
    topic.publish if topic.draft?
    card.reload.make_public
    flash[:fresh] = card.id
    flash[:published] = true
    redirect_to card
  end
end
