require "test_helper"

class Assistant::ReplyJobTest < ActiveJob::TestCase
  test "it runs the conversation on the message" do
    message = assistant_conversations(:on_aldea).ask("Hola")
    ran = nil
    message.conversation.define_singleton_method(:reply_to) { |instruction| ran = instruction }

    Assistant::ReplyJob.new(message).perform_now

    assert_equal message, ran
  end
end
