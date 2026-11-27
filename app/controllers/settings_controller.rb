# Your settings: who you are (Google's name and email, your picture) and signing out. Update changes your picture;
# an empty one removes it, and none at all (saving the picture you have) leaves it as it is.
class SettingsController < ApplicationController
  def show
  end

  def update
    Current.user.update(params.expect(user: [ :avatar ])) if params.key?(:user)
    redirect_to settings_path
  end
end
