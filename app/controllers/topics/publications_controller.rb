# "Publicar", on the page of an unpublished card, for its creator only: from then on everyone sees it.
class Topics::PublicationsController < ApplicationController
  def create
    topic = Topic.saved.where(creator: Current.user, published: false).find(params[:topic_id])
    topic.make_public
    flash[:fresh] = topic.id
    redirect_to topic
  end
end
