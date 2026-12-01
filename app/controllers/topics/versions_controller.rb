# The form saving its draft into the card, every so often while it's edited or from its floppy disk (which says so
# with `button`); and the card's history taking it back to one of its versions, on its draft, to go on from there in
# the form.
class Topics::VersionsController < ApplicationController
  def create
    @topic = Topic.where(draft: true).find(params[:topic_id])
    @topic.save_card
    @saved = params[:button] ? :button : :auto
  end

  def update
    version = Topic::Version.find(params[:id])
    raise ActiveRecord::RecordNotFound unless version.topic.visible_to?(Current.user)
    draft = version.topic.edit_draft
    draft.go_back_to(version)
    redirect_to edit_topic_path(draft)
  end
end
