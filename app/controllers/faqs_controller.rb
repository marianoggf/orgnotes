# How the app is used, from the avatar menu.
class FaqsController < ApplicationController
  def show
    @intro_video = IntroVideo.new
    @claude_videos = { install: IntroVideo.new(:claude_install), use: IntroVideo.new(:claude_use) }
    @organizations = @intro_video.organizations
    record_page_view "faq"
  end
end
