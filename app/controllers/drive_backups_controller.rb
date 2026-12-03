# Your own copy of the backup in your Google Drive (decision 91), turned on and off from settings. "Activar" asks
# Google (the google_drive provider, config/initializers/omniauth.rb), which comes back to create with the token to
# keep. Destroy is "Desactivar".
class DriveBackupsController < ApplicationController
  def create
    if DriveBackup.turn_on(Current.user, request.env["omniauth.auth"]&.credentials)
      redirect_to settings_path, notice: t(".turned_on")
    else
      redirect_to settings_path, alert: t(".no_permission")
    end
  end

  def destroy
    Current.user.drive_backup&.destroy
    redirect_to settings_path, notice: t(".turned_off")
  end
end
