# The switch of the assistant's proposals in Configuración (decision 125): for everyone, turned on or off only by the
# developer strategy's session or Mariano.
class Settings::ProposalsController < ApplicationController
  before_action { head :not_found unless switches? }

  def update
    Setting.current.update!(params.expect(setting: [ :proposals ]))
    redirect_to settings_path
  end
end
