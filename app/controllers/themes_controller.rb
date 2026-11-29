# The company pages' look, switched from the avatar menu, back on the page it was switched from.
class ThemesController < ApplicationController
  def update
    Current.user.update!(theme: params.expect(:theme))
    redirect_back_or_to root_path
  end
end
