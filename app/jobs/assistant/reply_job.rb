# Claude's answer to what the user just said: runs the conversation (Assistant::Conversation#reply_to), which
# streams what happens to the page. One run at a time per conversation.
class Assistant::ReplyJob < ApplicationJob
  limits_concurrency to: 1, key: ->(message) { message.conversation }

  def perform(message)
    message.conversation.reply_to(message)
  end
end
