namespace :intro_video do
  desc "Record the introductory video's voice again, after changing what it says in the locale"
  task record: :environment do
    video = IntroVideo.new
    video.record

    video.scenes.each { |scene| puts format("%-10s starts at %5.1fs and lasts %4.1fs", scene.key, scene.start, scene.length) }
    puts format("The video lasts %.1fs", video.length)
    abort "That is over the #{IntroVideo::LONGEST} seconds it may last: shorten what it says" if video.length > IntroVideo::LONGEST
  end

  desc "Mix the introductory video's voice and music again, after changing the music or how loud it is"
  task mix: :environment do
    IntroVideo.new.mix
  end
end
