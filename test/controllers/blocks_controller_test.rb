require "test_helper"

class BlocksControllerTest < ActionDispatch::IntegrationTest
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
    picture = @draft.blocks.second

    patch block_url(picture), params: { block: { new_files: [ fixture_file_upload("photo.jpg", "image/jpeg") ] } }, as: :turbo_stream

    assert_select "turbo-stream[action=replace][target=#{ActionView::RecordIdentifier.dom_id(picture)}] .pics i", 2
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
end
