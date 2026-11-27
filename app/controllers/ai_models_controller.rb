# The slider beside the assistant's button picks the model every call to Claude uses (AiModel). Nothing comes back:
# the slider already shows the pick. Only routed on a local machine.
class AiModelsController < ApplicationController
  def update
    head AiModel.pick(params[:model]) ? :no_content : :unprocessable_entity
  end
end
