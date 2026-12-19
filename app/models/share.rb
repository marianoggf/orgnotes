# What a phone shares to the app from another one (decision 134): a WhatsApp voice note or message, a photo, a PDF.
# Android hands it over when the user picks the app in its "Compartir" list (the manifest's share_target), and it
# waits here, the user's own, until they say where it goes: a new card, or one there is, which the assistant
# recommends three at a time. Nothing of it is on a card until the card's assistant is sent it from the card's
# field, where it waits with what to do already written. A share is kept for a day.
class Share < ApplicationRecord
  KEPT = 1.day
  # How much of what's shared is taken: a long message whole, and what a "Compartir" of several files brings.
  LONGEST = 20_000
  FILES = 10
  # How many cards one recommendation brings.
  ROUND = 3
  # How long a round may take: one that never came back (the app restarted under it) stops counting after this.
  STUCK = 10.minutes

  Recommended = Data.define(:topic, :reason)

  belongs_to :user
  has_many_attached :files

  scope :stale, -> { where(created_at: ..KEPT.ago) }

  # What Android sent: a title and a text (a link comes inside either: Android has no field for it), and files. Nil
  # when it brought nothing. The shares from before the day they're kept go as a new one comes.
  def self.receive(user, title: nil, text: nil, url: nil, files: nil)
    stale.destroy_all
    text = [ title, text, url ].map { |part| part.to_s.strip }.compact_blank.uniq.join("\n").first(LONGEST)
    uploads = Array(files).compact_blank.first(FILES)
    create!(user: user, text: text, files: uploads) if text.present? || uploads.any?
  end

  # Its files, in the order they came.
  def blobs
    files.blobs.sort_by(&:id)
  end

  # The ones to listen to: audios, and videos for what's said in them.
  def heard
    blobs.select { |blob| Transcript.heard?(blob) }
  end

  # What it is, for the words that name it: one audio, one picture, one video, one file of another kind, several
  # files, or only a text.
  def kind
    blobs = self.blobs
    if blobs.empty? then :text
    elsif blobs.many? then :files
    elsif blobs.first.audio? then :audio
    elsif blobs.first.image? then :picture
    elsif blobs.first.video? then :video
    else :file
    end
  end

  # What waits written in the card's field for the card's assistant, to send as it is or changed: what to do with
  # the files, which wait over it, and the text that was shared, whole.
  def instruction(new_card: false)
    [ I18n.t("shares.instruction.#{new_card ? :create : :update}.#{kind}"), (I18n.t("shares.instruction.quote", text: text) if text.present?) ].compact.join(" ")
  end

  def recommending?
    recommending_at.present? && recommending_at.after?(STUCK.ago)
  end

  # Asks for three cards more, in the background: the page is told when they're there.
  def recommend_later
    update!(recommending_at: Time.current, error: nil)
    RecommendJob.perform_later(self)
  end

  # Three cards more it could go to, after the ones recommended before: first what its audios and videos say is
  # written out, since that's what the assistant goes by, then the assistant picks. A round with no cards says there
  # are no more alike. A failure leaves the rounds as they were and says why; so does a recording that couldn't be
  # transcribed when there's nothing else to go by, since its file name says nothing.
  def recommend
    unheard = heard.reject { |blob| transcribed?(blob) }
    if unheard.any? && unheard == blobs && text.blank?
      update!(recommending_at: nil, error: "untranscribed")
    else
      recommendation = Recommendation.new(self)
      picks = recommendation.results
      update!(recommending_at: nil, error: recommendation.error, recommended: recommendation.error ? recommended : recommended + [ picks ])
    end
  ensure
    # Whatever happened, the page stops waiting: a round that broke some other way says it failed.
    update_columns(recommending_at: nil, error: "failed") if recommending_at
    broadcast_replace_to self, target: "share", partial: "shares/share", locals: { share: self }
  end

  # The cards of the latest round, each with why it's alike, leaving out one the user no longer sees.
  def latest
    recommendations(recommended.last.to_a)
  end

  # Every card recommended so far, in the order they came.
  def recommendations(picks = recommended.flatten(1))
    topics = Topic.saved.visible_to(user).includes(:kind, :organization).where(id: picks.map { |pick| pick["topic_id"] }).index_by(&:id)
    picks.filter_map { |pick| Recommended.new(topics[pick["topic_id"]], pick["reason"]) if topics[pick["topic_id"]] }
  end

  def recommended?
    recommended.any?
  end

  # The last round found no card: there are no more alike.
  def exhausted?
    recommended? && recommended.last.empty?
  end

  private
    # Whether what the recording says is known, transcribing it now when it hasn't been.
    def transcribed?(blob)
      Transcript.of(blob)
      true
    rescue Transcript::Error => error
      Rails.logger.error(error.message)
      false
    end
end
