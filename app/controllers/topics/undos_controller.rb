# The form's undo: the card and its draft go back a version.
class Topics::UndosController < ApplicationController
  def create
    @topic = Topic.where(draft: true).find(params[:topic_id])
    @topic.undo
  end
end
