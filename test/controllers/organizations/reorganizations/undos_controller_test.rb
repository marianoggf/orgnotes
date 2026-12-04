require "test_helper"

class Organizations::Reorganizations::UndosControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:mariano)
    @aldea = organizations(:aldea)
    @reorganization = Organization::Reorganization.create!(organization: @aldea, user: users(:mariano))
    @reorganization.propose("x", [ { "verb" => "rename", "what" => "x", "why" => "y", "cards" => [ { "topic_id" => topics(:about).id.to_s, "title" => "Qué hacen" } ] } ])
    @reorganization.apply([ 0 ])
  end

  test "Deshacer takes back the last one applied, and says so" do
    post organization_reorganization_undo_url(@aldea)

    assert_redirected_to organization_url(@aldea)
    assert_equal "Se deshizo la reorganización.", flash[:notice]
    assert_equal "A qué se dedican", topics(:about).reload.title
  end

  test "someone else's isn't theirs to undo" do
    @reorganization.update!(user: users(:ana))

    post organization_reorganization_undo_url(@aldea)

    assert_nil flash[:notice]
    assert_equal "Qué hacen", topics(:about).reload.title
  end

  test "once a card it changed was edited, it does nothing" do
    topics(:about).revise { topics(:about).update!(title: "Otra") }

    post organization_reorganization_undo_url(@aldea)

    assert_nil flash[:notice]
    assert_equal "Otra", topics(:about).reload.title
  end
end
