require "test_helper"

class AiModelsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "the slider shows the pick and saves a new one" do
    with_ai_model("sonnet") do
      get organization_url(organizations(:aldea))
      assert_select "form.slider[action='#{ai_model_path}'][role=radiogroup]" do
        assert_select "input[type=radio][name=model]", 3
        assert_select "input[type=radio][value=sonnet][checked]"
        assert_select ".slider-name", "Haiku"
      end

      patch ai_model_url, params: { model: "opus" }, as: :turbo_stream
      assert_response :no_content
      assert_equal "opus", AiModel.picked

      patch ai_model_url, params: { model: "off" }, as: :turbo_stream
      assert_response :unprocessable_entity
      assert_equal "opus", AiModel.picked
    end
  end

  test "the slider is on pages without the assistant too" do
    get edit_topic_url(topics(:new_draft))
    assert_select ".ai", 0
    assert_select "form.slider[action='#{ai_model_path}']"
  end
end
