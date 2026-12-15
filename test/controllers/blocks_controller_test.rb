require "test_helper"
require "turbo/broadcastable/test_helper"

class BlocksControllerTest < ActionDispatch::IntegrationTest
  include Turbo::Broadcastable::TestHelper

  setup do
    sign_in_as users(:mariano)
    @draft = topics(:papers).edit_draft
  end

  test "a type adds an empty block at the end of the form" do
    assert_difference "@draft.blocks.count" do
      post topic_blocks_url(@draft), params: { type: "people" }, as: :turbo_stream
    end

    assert_response :success
    assert_select "turbo-stream[action=append][target=blocks] form.part[data-type=people]"
    assert_equal "Block::People", @draft.blocks.last.type
  end

  test "the + above a part adds the new block before it" do
    todo, picture = @draft.blocks.ordered.to_a

    post topic_blocks_url(@draft), params: { type: "text", position: 2 }, as: :turbo_stream

    assert_select "turbo-stream[action=before][target=#{ActionView::RecordIdentifier.dom_id(picture)}] form.part[data-type=text]"
    assert_equal [ todo, Block.order(:id).last, picture ].map(&:id), @draft.blocks.ordered.ids
  end

  test "pictures added above a part come in together, in order, before it" do
    todo, picture = @draft.blocks.ordered.to_a
    files = [ fixture_file_upload("photo.jpg", "image/jpeg"), fixture_file_upload("photo.jpg", "image/jpeg") ]

    post topic_blocks_url(@draft), params: { type: "picture", files: files, position: 1 }, as: :turbo_stream

    assert_select "turbo-stream[action=before][target=#{ActionView::RecordIdentifier.dom_id(todo)}]", 2
    assert_equal [ *Block.order(:id).last(2).map(&:id), todo.id, picture.id ], @draft.blocks.ordered.ids
  end

  test "a picture comes in with its file, one block for each picked, across the card" do
    files = [ fixture_file_upload("photo.jpg", "image/jpeg"), fixture_file_upload("photo.jpg", "image/jpeg"), fixture_file_upload("acta.pdf", "application/pdf") ]

    assert_difference "@draft.blocks.count", 2 do
      post topic_blocks_url(@draft), params: { type: "picture", files: files }, as: :turbo_stream
    end

    assert_select "turbo-stream[action=append][target=blocks] form.part[data-type=picture] .media img", 2
    assert_select ".pics-add", 0
    assert_equal [ 1, 1 ], @draft.blocks.last(2).map { |block| block.files.count }
  end

  test "an audio comes in with its file, one block for each picked, playing on the form under its name" do
    files = [ fixture_file_upload("nota_de_voz.opus", "audio/ogg"), fixture_file_upload("photo.jpg", "image/jpeg") ]

    assert_difference "@draft.blocks.count" do
      post topic_blocks_url(@draft), params: { type: "audio", files: files }, as: :turbo_stream
    end

    assert_select "turbo-stream[action=append][target=blocks] form.part[data-type=audio]" do
      assert_select ".card-audios .doc-name", text: "nota_de_voz.opus"
      assert_select ".card-audios audio[controls][src]"
    end
  end

  test "a picture with no file adds nothing" do
    assert_no_difference "@draft.blocks.count" do
      post topic_blocks_url(@draft), params: { type: "picture" }, as: :turbo_stream
    end
  end

  test "the documents picked come in together, in one block, with their names" do
    files = [ fixture_file_upload("acta.pdf", "application/pdf"), fixture_file_upload("photo.jpg", "image/jpeg") ]

    assert_difference "@draft.blocks.count" do
      post topic_blocks_url(@draft), params: { type: "document", files: files }, as: :turbo_stream
    end

    assert_select "turbo-stream[action=append][target=blocks] form.part[data-type=document]"
    assert_equal [ "acta.pdf", "photo.jpg" ], @draft.blocks.last.content.map(&:second)
  end

  test "documents with no file add nothing" do
    assert_no_difference "@draft.blocks.count" do
      post topic_blocks_url(@draft), params: { type: "document" }, as: :turbo_stream
    end
  end

  test "an unknown type adds nothing" do
    post topic_blocks_url(@draft), params: { type: "date" }, as: :turbo_stream

    assert_response :not_found
  end

  test "only a draft gets blocks" do
    post topic_blocks_url(topics(:about)), params: { type: "text" }, as: :turbo_stream

    assert_response :not_found
  end

  test "a block saves as it's typed" do
    todo = @draft.blocks.first

    patch block_url(todo), params: { block: { lines: { "0" => { done: "0", text: "Llamar" }, "1732" => { done: "1", text: "Firmar" } } } }

    assert_response :no_content
    assert_equal [ [ false, "Llamar" ], [ true, "Firmar" ] ], todo.reload.content
  end

  test "a text block takes its text" do
    text = @draft.blocks.create!(type: "Block::Text")

    patch block_url(text), params: { block: { content: "Hola" } }

    assert_equal "Hola", text.reload.content
  end

  test "an upload comes back with the block redrawn" do
    document = @draft.blocks.create!(type: "Block::Document")

    patch block_url(document), params: { block: { new_files: [ fixture_file_upload("acta.pdf", "application/pdf") ] } }, as: :turbo_stream

    assert_select "turbo-stream[action=replace][target=#{ActionView::RecordIdentifier.dom_id(document)}] .doc-row", 1
  end

  test "a block moves" do
    picture = @draft.blocks.second

    patch block_url(picture), params: { position: 1 }

    assert_equal [ "Block::Picture", "Block::Todo" ], @draft.blocks.reload.map(&:type)
  end

  test "a block is removed" do
    assert_difference "@draft.blocks.count", -1 do
      delete block_url(@draft.blocks.first), as: :turbo_stream
    end

    assert_select "turbo-stream[action=remove]"
  end

  test "a saved topic's blocks don't change" do
    patch block_url(blocks(:about_text)), params: { block: { content: "Otro" } }

    assert_response :not_found
    assert_equal "Engorde de ganado en un campo de Mendoza.", blocks(:about_text).reload.content
  end

  test "a block saved shows, drawn again, on the others' forms open on the card, but not the tab it came from" do
    text = @draft.blocks.create!(type: "Block::Text")

    streams = capture_turbo_stream_broadcasts([ @draft, :editors ]) do
      patch block_url(text), params: { block: { content: "Hola" } }, headers: { "X-Card-Tab" => "tab-1" }
    end

    stream = streams.sole
    assert_equal [ "replace", ActionView::RecordIdentifier.dom_id(text), "tab-1" ], %w[ action target data-tab ].map { stream[it] }
    assert_equal "Hola", stream.at_css("template textarea").text.strip
  end

  test "a block added shows where it goes on the others' forms" do
    todo = @draft.blocks.ordered.first

    streams = capture_turbo_stream_broadcasts([ @draft, :editors ]) do
      post topic_blocks_url(@draft), params: { type: "text", position: 1 }, as: :turbo_stream
    end

    assert_equal [ [ "before", ActionView::RecordIdentifier.dom_id(todo) ] ], streams.map { |stream| [ stream["action"], stream["target"] ] }
    assert streams.sole.at_css("template form.part[data-type=text]")
  end

  test "a block moved is taken out of the others' forms and put back where it went" do
    todo, picture = @draft.blocks.ordered.to_a

    streams = capture_turbo_stream_broadcasts([ @draft, :editors ]) { patch block_url(picture), params: { position: 1 } }

    assert_equal [ [ "remove", ActionView::RecordIdentifier.dom_id(picture) ], [ "before", ActionView::RecordIdentifier.dom_id(todo) ] ],
      streams.map { |stream| [ stream["action"], stream["target"] ] }
  end

  test "a block removed goes from the others' forms" do
    todo = @draft.blocks.first

    streams = capture_turbo_stream_broadcasts([ @draft, :editors ]) { delete block_url(todo), as: :turbo_stream }

    assert_equal [ [ "remove", ActionView::RecordIdentifier.dom_id(todo) ] ], streams.map { |stream| [ stream["action"], stream["target"] ] }
  end
end
