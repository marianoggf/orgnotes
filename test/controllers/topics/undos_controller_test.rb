require "test_helper"
require "turbo/broadcastable/test_helper"

class Topics::UndosControllerTest < ActionDispatch::IntegrationTest
  include Turbo::Broadcastable::TestHelper

  setup { sign_in_as users(:mariano) }

  test "undo takes back the card's last change, whoever made it, on the others' forms too" do
    draft = topics(:papers).edit_draft
    Current.set(user: users(:ana)) do
      draft.update!(title: "Papeles al día")
      draft.save_card
    end

    streams = capture_turbo_stream_broadcasts([ draft, :editors ]) do
      post topic_undo_url(draft), as: :turbo_stream, headers: { "X-Card-Tab" => "tab-1" }
    end

    assert_equal "Papeles", topics(:papers).reload.title
    assert_equal %w[ topic_title topic_kind blocks card_history ], streams.map { |stream| stream["target"] }
    assert streams.all? { |stream| stream["data-tab"] == "tab-1" }
  end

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
