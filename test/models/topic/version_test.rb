require "test_helper"

class Topic::VersionTest < ActiveSupport::TestCase
  TEXT = { "type" => "Block::Text", "content" => "Hola" }
  DATES = { "type" => "Block::Event", "content" => [ [ "1/1", "Algo" ] ] }

  def version(title: "Papeles", kind: kinds(:general), blocks: [ TEXT, DATES ])
    Topic::Version.new(topic: topics(:papers), title: title, kind: kind, blocks: blocks)
  end

  test "a version the same as the one before changed nothing" do
    assert_empty version.changes_since(version)
  end

  test "a version says when the name or the kind changed" do
    assert_equal [ [ :title ], [ :kind ] ], version(title: "Papeles al día", kind: kinds(:staff)).changes_since(version)
  end

  test "a part of a type both versions have is changed; one only the new or the old has is added or removed" do
    changed = version(blocks: [ TEXT.merge("content" => "Chau"), { "type" => "Block::Video", "content" => [] } ])
    assert_equal [ [ :changed, "text" ], [ :added, "video" ], [ :removed, "event" ] ], changed.changes_since(version)
  end

  test "parts kept as they were but moved change only the order" do
    assert_equal [ [ :order ] ], version(blocks: [ DATES, TEXT ]).changes_since(version)
    assert_equal [ [ :changed, "text" ] ], version(blocks: [ DATES, TEXT.merge("content" => "Chau") ]).changes_since(version)
  end
end
