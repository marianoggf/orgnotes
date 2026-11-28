# An idea or a problem from the footer's modal. The modal then says thanks.
class FeedbacksController < ApplicationController
  def create
    feedback = Current.user.feedbacks.new(comment: params[:comment].to_s, page: params[:page].presence, revision: Rails.configuration.x.revision)
    if feedback.save
      render turbo_stream: turbo_stream.replace("feedback_form", partial: "feedbacks/thanks")
    else
      head :unprocessable_entity
    end
  end
end
