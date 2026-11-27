# Your settings: who you are (Google's name and email, your picture) and signing out. Update changes your picture
# (an empty one removes it, and none at all, saving the picture you have, leaves it as it is), or turns the AI on
# or off from your menu, back on the page you were on.
class SettingsController < ApplicationController
  def show
  end

  def update
    Current.user.update(params.expect(user: [ :avatar, :ai_enabled ])) if params.key?(:user)
    redirect_back_or_to settings_path
  end
end
