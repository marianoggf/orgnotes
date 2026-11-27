# Whether the app calls Claude. In development and tests it can be turned off from the avatar menu ("Usar IA"), so
# trying things out spends nothing; then the search and the assistant say the AI is off instead (decision 31).
# It's a file in tmp/, one per environment so tests don't read development's, the way `bin/rails dev:cache` turns
# caching on. Nothing can create it in production, so there the AI is always on.
module AiCalls
  extend self

  def off?
    file.exist?
  end

  def on=(on)
    on ? FileUtils.rm_f(file) : FileUtils.touch(file)
  end

  def file
    Rails.root.join("tmp", "ai-off-#{Rails.env}.txt")
  end
end
