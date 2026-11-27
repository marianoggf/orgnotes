# Your settings: who you are (Google's name and email, your picture) and signing out. Update changes your picture;
# an empty one removes it.
class SettingsController < ApplicationController
  def show
  end

  def update
    Current.user.update(params.expect(user: [ :avatar ]))
    redirect_to settings_path
  end
end
