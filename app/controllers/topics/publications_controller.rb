# "Publicar", for the creator of an unpublished card only: from then on everyone sees it. From the card's form it's the
# draft, which is saved into the card one last time first, and the card opens on its form again, saying it's published.
class Topics::PublicationsController < ApplicationController
  def create
    topic = Topic.find(params[:topic_id])
    card = Topic.saved.not_deleted.where(creator: Current.user, published: false).find(topic.draft? ? topic.original_id : topic.id)
    topic.save_card if topic.draft?
    card.reload.make_public
    flash[:published] = true
    redirect_to topic.draft? ? edit_topic_path(topic) : card
  end
end
