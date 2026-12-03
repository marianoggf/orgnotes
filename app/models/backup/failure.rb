# A nightly backup that failed, on the server or on its way to R2, filed as a Bug in Linear's Triage so it doesn't go
# unnoticed (decision 87). It's the app's own issue, in no user's name.
class Backup::Failure
  def initialize(error, at: Time.current)
    @error, @at = error, at
  end

  # Files it and returns its URL, or nil without the app's Linear credentials.
  def report(linear = Linear.new)
    return unless linear.configured?

    linear.file(title: I18n.t("backups.failure.title", date: @at.to_date.iso8601), description: description,
      user: nil, type: "Bug", area_label_id: Rails.configuration.x.feedback_linear[:infra_label_id])
  end

  def description
    "#{I18n.t("backups.failure.body")}\n\n```\n#{@error.class}: #{@error.message}\n```"
  end
end
