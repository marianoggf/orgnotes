require "test_helper"

class SettingTest < ActiveSupport::TestCase
  test "the app's settings are one row, made the first time they're read, with the proposals off" do
    assert_difference -> { Setting.count }, 1 do
      assert_not Setting.proposals?
    end

    Setting.current.update!(proposals: true)

    assert_no_difference -> { Setting.count } do
      assert Setting.proposals?
    end
  end
end
