# The form's redo: the card and its draft go forward to the version undone.
class Topics::RedosController < ApplicationController
  def create
    @topic = Topic.where(draft: true).find(params[:topic_id])
    @topic.redo
    render "topics/undos/create"
  end
end
