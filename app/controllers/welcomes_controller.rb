# The welcome bubble on the home page, for whoever hasn't closed it yet. Closing it is for good: from its ×, back to
# the home page, or from its link, on to the frequent questions.
class WelcomesController < ApplicationController
  def destroy
    Current.user.update!(welcome_closed_at: Time.current)
    redirect_to params[:to] == "faq" ? faq_path : root_path
  end
end
