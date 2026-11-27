# "Usar IA" in the avatar menu turns the AI's calls on or off (AiCalls), back on the page it was used from. Only
# routed in development and tests.
class AiCallsController < ApplicationController
  def update
    AiCalls.on = params[:on] == "true"
    redirect_back_or_to root_path
  end
end
