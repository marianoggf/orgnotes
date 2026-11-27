require "test_helper"

class Topics::UndosControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "undo and redo redraw the card's title, blocks and history" do
    draft = topics(:papers).edit_draft
    draft.update!(title: "Papeles al día")
    draft.save_card

    post topic_undo_url(draft), as: :turbo_stream

    assert_equal "Papeles", topics(:papers).reload.title
    assert_select "turbo-stream[target=topic_title] input[value=Papeles]"
    assert_select "turbo-stream[action=update][target=blocks] form.part", 2
    assert_select "turbo-stream[target=card_history]"

    post topic_redo_url(draft), as: :turbo_stream

    assert_equal "Papeles al día", topics(:papers).reload.title
    assert_select "turbo-stream[target=topic_title] input[value='Papeles al día']"
  end
end
