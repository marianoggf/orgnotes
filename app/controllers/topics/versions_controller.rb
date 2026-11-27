# The form saving its draft into the card, every so often while it's edited.
class Topics::VersionsController < ApplicationController
  def create
    @topic = Topic.where(draft: true).find(params[:topic_id])
    @topic.save_card
  end
end
