# How the app is used, from the avatar menu.
class FaqsController < ApplicationController
  def show
    @intro_video = IntroVideo.new
    # Its first scene is the home page, with the companies as the home page lists them.
    @organizations = Organization.alphabetically.with_attached_logo
  end
end
