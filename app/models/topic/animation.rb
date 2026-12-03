# A video of a card, asked for with "Hacer un video" on its page (decision 87), a beta. Claude writes its script from
# the card and the user's instructions (Script), Piper says it (Voice), and the user sees it in the modal: they put it
# on the card, first, or ask for a change, which is another video, based on this one. Each one asked for is one of the
# user's PER_MONTH, unless it failed.
#
# Its status: working while it's made (AnimationJob), then ready, or failed; accepted once it's on the card, and
# discarded when the user starts again.
class Topic::Animation < ApplicationRecord
  PER_MONTH = 5
  # Times Claude may write the script again when it isn't valid.
  TRIES = 3

  belongs_to :topic
  belongs_to :user
  belongs_to :based_on, class_name: "Topic::Animation", optional: true
  has_one_attached :audio

  enum :status, %w[ working ready failed accepted discarded ].index_by(&:itself)

  scope :counted, -> { where.not(status: :failed) }
  scope :shown, -> { where(status: %i[ working ready failed ]) }

  normalizes :instructions, with: ->(text) { text.strip }

  # How many videos `user` can still ask for this month.
  def self.remaining_for(user)
    [ PER_MONTH - user.topic_animations.counted.where(created_at: Time.current.all_month).count, 0 ].max
  end

  # The video `user` is on for `topic`, the modal shows it: being made, ready to see, or failed. None when they
  # haven't asked for one, or it's on the card or was put aside.
  def self.current(topic, user)
    where(topic: topic, user: user).shown.order(:id).last
  end

  # Makes the video: the script, then the voice. Whatever happens, the modal is told.
  def make
    script = write_script
    audio = Voice.record(script.says)
    self.audio.attach(io: StringIO.new(audio.wav), filename: "video.wav", content_type: "audio/wav")
    update!(script: script.kept(audio.timings), status: :ready)
  rescue Script::Invalid, Voice::Error, Anthropic::Errors::Error => error
    Rails.logger.error("The video of topic #{topic_id} failed: #{error.class}: #{error.message}")
    update!(status: :failed, failure: error.is_a?(Voice::Error) ? "voice" : "script")
  ensure
    broadcast
  end

  # "Ponerlo en la tarjeta": the video goes first on the card, as one version of it, to undo from its history.
  def accept
    transaction do
      topic.revise do
        block = topic.blocks.create!(type: "Block::Animation", content: script.merge("audio" => audio.blob.id),
          files: [ audio.blob, *ActiveStorage::Blob.where(id: script["scenes"].filter_map { |scene| scene["picture"] }) ])
        block.move_to(1)
      end
      accepted!
    end
  end

  # The script Claude writes, valid, or Script::Invalid after TRIES.
  def write_script
    messages = [ { role: "user", content: request_text } ]
    TRIES.times do
      response = client.beta.messages.create(**request(messages))
      raise Script::Invalid, "Claude declined (#{response.stop_reason})" unless response.stop_reason == :end_turn

      text = response.content.select { |block| block.type == :text }.map(&:text).join
      script = Script.new(JSON.parse(text), pictures: pictures)
      return script if script.valid?

      messages += [ { role: "assistant", content: text }, { role: "user", content: "Fix these and write the whole script again:\n#{script.errors.join("\n")}" } ]
    rescue JSON::ParserError
      messages += [ { role: "assistant", content: text }, { role: "user", content: "That wasn't the JSON asked for. Write the whole script again." } ]
    end
    raise Script::Invalid, "The script wasn't valid after #{TRIES} tries"
  end

  # The script as Claude wrote it, for Claude to change: without the timings, and each photo by its picture's number.
  def written
    scenes = script["scenes"].map do |scene|
      scene = scene.except("start", "length")
      scene["picture"] ? scene.merge("picture" => pictures.index { |blob| blob.id == scene["picture"] }.to_i + 1) : scene
    end
    { "scenes" => scenes }
  end

  # The card's pictures, in order, which photo scenes show by their number.
  def pictures
    @pictures ||= topic.blocks.select { |block| block.is_a?(Block::Picture) }.flat_map { |block| block.files_with_labels }.map(&:first)
  end

  private
    def client
      Anthropic::Client.new(api_key: Rails.application.credentials.dig(:anthropic, :api_key))
    end

    def request(messages)
      {
        model: AiModel.id, max_tokens: 16_000,
        output_config: { effort: :low, format: { type: :json_schema, schema: Script.schema } },
        system_: system_prompt, messages: messages
      }.merge(AiModel.fallbacks)
    end

    def system_prompt
      <<~PROMPT.strip
        You write the script of a short narrated video about one card of Affari Ferrari, a small private app where a family keeps everything about its companies: each company has cards, and a card is a title plus blocks. The video is for the family: it tells what the card says, clearly and warmly, in under a minute.

        A video is #{Script::SCENES.min} to #{Script::SCENES.max} scenes. Each scene is one of these techniques, a fixed animated template you only fill in:
        #{Script.described}

        Each scene also has "says": the sentence a voice says while the scene is on screen, at most #{Script::SAYS} characters, and at most #{Script::TOTAL} for the whole video. The voice is Argentine: write in Spanish as it's spoken in Argentina (vos), simple and natural, never like an advertisement. Write numbers, dates and abbreviations the way they're said aloud ("mil novecientos noventa", "el doce de marzo"), since a machine reads them, but in the fields on screen write them as they're written ("1990", "12/03").

        How to write it:
        - Everything comes from the card: never make up a fact, a name or a figure.
        - Start with cover and end with closing. In between, pick the technique that fits each part of the card, and don't repeat one unless the card asks for it.
        - What's on screen is short; what the voice says tells it. Don't read the screen aloud word for word.
        - Use photo only for the card's pictures, by their number in the list you're given, and only when there are any.
        - Follow the user's instructions when there are some, as long as the card supports them.
      PROMPT
    end

    def request_text
      card = topic.to_assistant(user)
      listed = pictures.each.with_index(1).map { |blob, number| "#{number}. #{blob.filename}" }
      [
        "The card, from #{topic.organization.name}:\n#{card.to_json}",
        listed.any? ? "Its pictures:\n#{listed.join("\n")}" : "It has no pictures.",
        based_on && "The video's script so far, to change as the instructions say:\n#{based_on.written.to_json}",
        instructions.present? ? "The user's instructions:\n#{instructions}" : "The user gave no instructions."
      ].compact.join("\n\n")
    end

    def broadcast
      broadcast_replace_to [ user, topic, :animation ], target: "animation-body", partial: "topics/animations/body",
        locals: { topic: topic, animation: self, remaining: self.class.remaining_for(user) }
    end
end
