require "test_helper"

class AiCallsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "the AI is turned off and on from the menu, back on the same page" do
    page = organization_url(organizations(:aldea))

    with_ai_calls_file do
      get page
      assert_select ".me-menu form[action='#{ai_calls_path}'] button.me-switch[role=menuitemcheckbox][aria-checked=true]", /Usar IA/
      assert_select ".me-menu form[action='#{ai_calls_path}'] input[name=on][value=false]"

      patch ai_calls_url, params: { on: false }, headers: { "HTTP_REFERER" => page }
      assert_redirected_to page
      assert AiCalls.off?

      get page
      assert_select ".me-switch[aria-checked=false]"
      assert_select ".me-menu input[name=on][value=true]"

      patch ai_calls_url, params: { on: true }
      assert_not AiCalls.off?
    end
  end
end
