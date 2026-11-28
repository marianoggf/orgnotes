# A thumb up or down for the assistant, from under the card's field, with what the user wrote. It keeps a copy of
# what's needed to see later what happened, since the conversation goes on and the prompt changes: the
# conversation as it was (with what each call to Claude returned), Claude's instructions, the card and the code's
# revision. A thumb down also becomes a Linear issue (Assistant::Feedback::Issue), to read and turn into a test case.
class Assistant::Feedback < ApplicationRecord
  VOTES = %w[ up down ].freeze
  # Kamal sets it on the server; in development it's the checkout's.
  REVISION = ENV.fetch("KAMAL_VERSION") { `git rev-parse --short HEAD 2>/dev/null`.strip.presence }

  belongs_to :user
  belongs_to :organization
  belongs_to :conversation, class_name: "Assistant::Conversation", optional: true

  normalizes :comment, with: ->(comment) { comment.strip.presence }
  validates :vote, inclusion: { in: VOTES }

  after_create_commit -> { Assistant::FeedbackIssueJob.perform_later(self) }, if: :down?

  # The user's thumb on a draft's form, with a copy of where things stand.
  def self.give(topic, user:, vote:, comment:)
    conversation = topic.conversations.find_by(user: user)
    create!(user: user, organization: topic.organization, conversation: conversation, vote: vote, comment: comment,
      card: topic.to_assistant, transcript: conversation&.messages&.map(&:to_transcript) || [],
      instructions: conversation&.instructions || {}, revision: REVISION)
  end

  def down?
    vote == "down"
  end

  # Files its Linear issue, once.
  def file_issue
    update!(issue_url: Issue.new(self).create) unless issue_url
  end
end
