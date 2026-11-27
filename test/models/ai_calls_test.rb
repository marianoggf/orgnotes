require "test_helper"

class AiCallsTest < ActiveSupport::TestCase
  test "the AI is on until it's turned off, and on again" do
    with_ai_calls_file do
      assert_not AiCalls.off?

      AiCalls.on = false
      assert AiCalls.off?

      AiCalls.on = true
      assert_not AiCalls.off?
    end
  end
end
