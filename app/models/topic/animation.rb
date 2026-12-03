# A video of a card, asked for with "Hacer un video" on its page (decision 87), a beta. Claude writes its script from
# the card and the user's instructions (Script), Piper says it (Voice), and the user sees it in the modal: they put it
# on the card, first, or ask for a change, which is another video, based on this one. Each one asked for is one of the
# user's PER_MONTH, unless it failed.
#
# Its status: working while it's made (AnimationJob), then ready, or failed; accepted once it's on the card, and
# discarded when the user starts again.
#
# None stays working for ever (decision 88). Making it ends in ready or failed whatever goes wrong, each step has
# only the time that's left of LIMIT, and one still working after LIMIT, because what made it died or never ran, is
# given up on as soon as anyone looks.
class Topic::Animation < ApplicationRecord
  PER_MONTH = 5
  # Times Claude may write the script again when it isn't valid.
  TRIES = 3
  # How long a video may take to make, from when it's asked for. Past it, it failed: "late".
  LIMIT = 10.minutes
  # How long Claude may take to answer once.
  ANSWER = 3.minutes

  # The time to make it ran out.
  class Late < StandardError; end

  belongs_to :topic
  belongs_to :user
  belongs_to :based_on, class_name: "Topic::Animation", optional: true
  has_one_attached :audio

  enum :status, %w[ working ready failed accepted discarded ].index_by(&:itself)

  # The ones that count as the month's: every one but those that failed, which keep why (failure) once put aside.
  scope :counted, -> { where(failure: nil) }
  scope :shown, -> { where(status: %i[ working ready failed ]) }
  scope :late, -> { working.where(created_at: ...LIMIT.ago) }

  normalizes :instructions, with: ->(text) { text.strip }

  # How many videos `user` can still ask for this month.
  def self.remaining_for(user)
    give_up_on_late
    [ PER_MONTH - user.topic_animations.counted.where(created_at: Time.current.all_month).count, 0 ].max
  end

  # The video `user` is on for `topic`, the modal shows it: being made, ready to see, or failed. None when they
  # haven't asked for one, or it's on the card or was put aside.
  def self.current(topic, user)
    give_up_on_late
    where(topic: topic, user: user).shown.order(:id).last
  end

  # The videos still being made after LIMIT failed: whatever made them is gone. Asked before anything is read, so no
  # one ever sees one working past its time, and it doesn't count as one of the month's.
  def self.give_up_on_late
    late.update_all(status: :failed, failure: "late", updated_at: Time.current)
  end

  # Asks for a video of `topic` for `user`, made away from the request, or a change of `based_on`, which stays to be
  # seen until the change is ready. Nil when the month's are used up or one is being made: one at a time for a user,
  # so two requests at once can't both get one.
  def self.ask(topic, user, instructions:, based_on: nil)
    animation = user.with_lock do
      shown = current(topic, user)
      next if remaining_for(user).zero? || shown&.working?

      shown.discarded! if shown && shown != based_on
      create!(topic: topic, user: user, based_on: based_on, instructions: instructions)
    end
    animation&.tap(&:enqueue)
  end

  # Hands it to the job that makes it. A queue that doesn't take it leaves it failed, not waiting for no one.
  def enqueue
    Topic::AnimationJob.perform_later(self)
  rescue StandardError => error
    Rails.logger.error("The video of topic #{topic_id} couldn't be queued: #{error.class}: #{error.message}")
    give_up("error")
  end

  # Makes the video: the script, then the voice. It ends ready or failed whatever happens, and the modal is told.
  # Only one being made is made: not one already given up on, nor one a job run twice finished the first time.
  def make
    return unless working?

    script = write_script
    audio = Voice.record(script.says, by: deadline)
    finish(script, audio)
  rescue StandardError => error
    Rails.logger.error("The video of topic #{topic_id} failed: #{error.class}: #{error.message}")
    give_up(failure_of(error))
  ensure
    broadcast
  end

  # When the time to make it runs out, and the seconds left until then.
  def deadline
    created_at + LIMIT
  end

  def time_left
    deadline - Time.current
  end

  # The video the modal plays: this one once it's ready, or the one it was changing when the change failed.
  def watchable
    return self if ready?

    based_on if failed? && based_on&.ready?
  end

  # "Ponerlo en la tarjeta": the video goes first on the card, as one version of it, to undo from its history. Once:
  # asked twice at the same time, it goes on the card one time.
  def accept
    with_lock do
      next unless ready?

      topic.revise do
        block = topic.blocks.create!(type: "Block::Animation", content: script.merge("audio" => audio.blob.id),
          files: [ audio.blob, *ActiveStorage::Blob.where(id: script["scenes"].filter_map { |scene| scene["picture"] }) ])
        block.move_to(1)
      end
      accepted!
      forget_failed_changes
    end
  end

  # "Descartar": the video is put aside, with the changes of it that failed, and the modal asks again.
  def put_aside
    with_lock do
      next if working?

      discarded!
      forget_failed_changes
    end
  end

  # The script Claude writes, valid, or Script::Invalid after TRIES. Claude gets what's left of the video's time to
  # answer, ANSWER at most, and Late when there's none.
  def write_script
    messages = [ { role: "user", content: request_text } ]
    TRIES.times do
      raise Late, "No time left to write the script" unless time_left.positive?

      response = client.beta.messages.create(**request(messages), request_options: { timeout: [ time_left, ANSWER ].min.to_f, max_retries: 1 })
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
    # Ready, with its voice, if it's still being made: one given up on meanwhile stays failed, and what was made for
    # it is dropped. The video it changes is put aside only now, when there's another to see.
    def finish(script, voice)
      with_lock do
        next unless working?

        audio.attach(io: StringIO.new(voice.wav), filename: "video.wav", content_type: "audio/wav")
        update!(script: script.kept(voice.timings), status: :ready)
        based_on.discarded! if based_on&.ready?
      end
    end

    # Failed, if it's still being made, in one statement: nothing to wait for, and nothing happens to one that's gone.
    def give_up(failure)
      self.class.working.where(id: id).update_all(status: :failed, failure: failure, updated_at: Time.current)
    end

    # Why it failed, for what the modal says: out of time, the voice, the script, or anything else.
    def failure_of(error)
      if error.is_a?(Late) || !time_left.positive? then "late"
      elsif error.is_a?(Voice::Error) then "voice"
      elsif error.is_a?(Script::Invalid) || error.is_a?(Anthropic::Errors::Error) then "script"
      else "error"
      end
    end

    def forget_failed_changes
      self.class.failed.where(based_on: self).update_all(status: :discarded, updated_at: Time.current)
    end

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

    # The modal is drawn again with the video the user is on now, which is another one if they've moved on since.
    def broadcast
      broadcast_replace_to [ user, topic, :animation ], target: "animation-body", partial: "topics/animations/body",
        locals: { topic: topic, animation: self.class.current(topic, user), remaining: self.class.remaining_for(user) }
    end
end
