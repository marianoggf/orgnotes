# Which Claude model every call uses: the search, the assistant's widget and the field under a card. Production is
# always on Opus. On a local machine it's the one picked with the slider beside the assistant's button, Haiku until
# one is picked, so trying things out spends little (decision 34). A file in tmp/, one per environment, the way
# `bin/rails dev:cache` turns caching on.
module AiModel
  extend self

  IDS = { "opus" => "claude-opus-5-5", "sonnet" => "claude-sonnet-5-5", "haiku" => "claude-haiku-5-5" }.freeze

  def picked
    return "opus" unless Rails.env.local?

    name = file.read.strip if file.exist?
    IDS.key?(name) ? name : "haiku"
  end

  # Saves the pick, if it's one of IDS.
  def pick(name)
    IDS.key?(name) && file.write(name).positive?
  end

  def id
    IDS.fetch(picked)
  end

  # A request Claude declines is tried again on the model Anthropic picks for it. Haiku has no such fallback.
  def fallbacks
    haiku? ? {} : { betas: [ "server-side-fallback-2026-07-01" ], fallbacks: :default }
  end

  # Haiku lacks the web search the assistant uses (the one with dynamic filtering).
  def web_search?
    !haiku?
  end

  def file
    Rails.root.join("tmp", "ai-model-#{Rails.env}.txt")
  end

  private
    def haiku?
      picked == "haiku"
    end
end
