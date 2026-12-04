require "test_helper"

class Organizations::Reorganizations::InstructionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:mariano)
    @aldea = organizations(:aldea)
    @conversation = Organization::Reorganization.start(@aldea, users(:mariano)).conversation
  end

  test "while it works, the bar says so" do
    get organization_reorganization_instruction_url(@aldea), as: :turbo_stream

    assert_response :success
    assert_select "turbo-stream[action=replace][target=instruction_bar] template .instruction-bar[data-state=working]"
    assert_select "turbo-stream[target=reorganization_changes]", 0
  end

  test "once it's done, the list is drawn again" do
    @conversation.messages.create!(role: "assistant", content: [], text: "Listo.")

    get organization_reorganization_instruction_url(@aldea), as: :turbo_stream

    assert_select "turbo-stream[action=replace][target=reorganization_changes]"
  end

  test "× stops it, and the field says so" do
    delete organization_reorganization_instruction_url(@aldea), as: :turbo_stream

    assert_equal :stopped, @conversation.reload.state
    assert_select "turbo-stream[target=instruction_question] template .ask-text", "Interrumpiste al asistente."
  end

  test "someone else's isn't there" do
    sign_in_as users(:ana)

    get organization_reorganization_instruction_url(@aldea), as: :turbo_stream

    assert_response :not_found
  end
end
