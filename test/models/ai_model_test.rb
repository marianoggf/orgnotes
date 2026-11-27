require "test_helper"

class AiModelTest < ActiveSupport::TestCase
  test "Haiku until another one is picked, and the pick holds" do
    with_ai_model do
      assert_equal "haiku", AiModel.picked
      assert_equal "claude-haiku-5-5", AiModel.id

      assert AiModel.pick("sonnet")
      assert_equal "claude-sonnet-5-5", AiModel.id
    end
  end

  test "a name that isn't a model isn't saved" do
    with_ai_model("opus") do
      assert_not AiModel.pick("gpt")
      assert_equal "opus", AiModel.picked
    end
  end

  test "production is always on Opus" do
    with_ai_model("haiku") do
      Rails.env = "production"
      assert_equal "claude-opus-5-5", AiModel.id
    ensure
      Rails.env = "test"
    end
  end

  test "Haiku has neither the fallback nor the web search" do
    with_ai_model("haiku") do
      assert_equal({}, AiModel.fallbacks)
      assert_not AiModel.web_search?
    end
    with_ai_model("sonnet") do
      assert_equal :default, AiModel.fallbacks[:fallbacks]
      assert AiModel.web_search?
    end
  end
end
