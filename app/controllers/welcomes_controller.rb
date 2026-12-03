# The welcome bubble on the home page, for whoever hasn't closed it yet. Closing it is for good: from its ×, back to
# the home page, or from its link, on to the frequent questions. The home page's script closes it in the background
# (JSON), since the sun still has things to say. The development panel opens it again (decision 101), to watch the
# sun's intro once more, as anyone gets it or, with `as=hunter`, as Mauricio does (decision 102).
class WelcomesController < ApplicationController
  before_action -> { head :not_found unless dev_panel? }, only: :create

  def create
    Current.user.update!(welcome_closed_at: nil)
    session[:welcome_as] = params[:as].presence_in(%w[ hunter ])
    redirect_to root_path
  end

  def destroy
    Current.user.update!(welcome_closed_at: Time.current)
    respond_to do |format|
      format.html { redirect_to params[:to] == "faq" ? faq_path : root_path }
      format.json { head :no_content }
    end
  end
end
