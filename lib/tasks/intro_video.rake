namespace :intro_video do
  desc "Record a video's voice again, after changing what it says in the locale: intro (the default), claude_install or claude_use"
  task :record, [ :name ] => :environment do |_, args|
    video = IntroVideo.new(args[:name] || "intro")
    video.record

    video.scenes.each { |scene| puts format("%-20s starts at %5.1fs and lasts %4.1fs", scene.key, scene.start, scene.length) }
    puts format("The video lasts %.1fs", video.length)
  end

  desc "Mix a video's voice and music again, after changing the music or how loud it is: intro (the default), claude_install or claude_use"
  task :mix, [ :name ] => :environment do |_, args|
    IntroVideo.new(args[:name] || "intro").mix
  end
end
