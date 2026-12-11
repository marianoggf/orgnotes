require "test_helper"

class CardEditorsChannelTest < ActionCable::Channel::TestCase
  setup do
    @draft = topics(:papers).edit_draft
    stub_connection current_user: users(:mariano)
  end

  test "a card's form open joins the card's channel" do
    subscribe topic_id: @draft.id, tab: "tab-1"

    assert subscription.confirmed?
    assert_has_stream_for @draft
  end

  test "someone else's unpublished card, or a card that isn't a draft, has no channel to join" do
    subscribe topic_id: topics(:others_idea).edit_draft.id, tab: "tab-1"
    assert subscription.rejected?

    subscribe topic_id: topics(:papers).id, tab: "tab-1"
    assert subscription.rejected?
  end

  test "a tab says it's there, with who it is" do
    subscribe topic_id: @draft.id, tab: "tab-1"

    assert_broadcast_on(CardEditorsChannel.broadcasting_for(@draft), event: "here", tab: "tab-1", user: users(:mariano).id,
      name: users(:mariano).name, avatar: avatar) do
      perform :here
    end
  end

  test "a tab says which part it writes in" do
    subscribe topic_id: @draft.id, tab: "tab-1"

    assert_broadcast_on(CardEditorsChannel.broadcasting_for(@draft), event: "typing", tab: "tab-1", user: users(:mariano).id,
      name: users(:mariano).name, avatar: avatar, part: "block_1") do
      perform :typing, part: "block_1"
    end
  end

  test "a tab that goes is said to have left" do
    subscribe topic_id: @draft.id, tab: "tab-1"

    assert_broadcast_on(CardEditorsChannel.broadcasting_for(@draft), event: "left", tab: "tab-1", user: users(:mariano).id,
      name: users(:mariano).name, avatar: avatar) do
      unsubscribe
    end
  end

  private
    def avatar
      ApplicationController.render(partial: "topics/editor", locals: { user: users(:mariano) })
    end
end
