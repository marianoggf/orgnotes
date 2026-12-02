# How the app is used, from the avatar menu.
class FaqsController < ApplicationController
  def show
    @intro_video = IntroVideo.new
    @organizations = @intro_video.organizations
  end
end
