# An idea or a problem from the footer's modal, filed while the user waits. The modal then says thanks or, when it
# couldn't be sent, shows the form again with what they wrote.
class FeedbacksController < ApplicationController
  def create
    feedback = Current.user.feedbacks.new(comment: params[:comment].to_s, page: params[:page].presence, revision: Rails.configuration.x.revision)
    if feedback.deliver
      render turbo_stream: turbo_stream.replace("feedback_form", partial: "feedbacks/thanks")
    else
      render turbo_stream: turbo_stream.replace("feedback_form", partial: "feedbacks/form", locals: { feedback: feedback, failed: true }),
        status: :unprocessable_entity
    end
  end
end
