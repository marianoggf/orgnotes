require "test_helper"

class Assistant::Tools::AddPictureTest < ActiveSupport::TestCase
  setup do
    @conversation = assistant_conversations(:on_draft)
    @draft = topics(:new_draft)
    @photo = file_fixture("photo.jpg").binread
  end

  test "it downloads the picture at the address into a picture block, with its caption" do
    tool = answering("https://upload.wikimedia.org/san-martin.jpg" => ok("image/jpeg", @photo))

    result = tool.call("url" => "https://upload.wikimedia.org/san-martin.jpg", "caption" => " Retrato de San Martín ")

    block = @draft.blocks.sole
    assert_equal "Added. Its id is #{block.id}.", result
    assert_instance_of Block::Picture, block
    blob, caption = block.files_with_labels.sole
    assert_equal "Retrato de San Martín", caption
    assert_equal "san-martin.jpg", blob.filename.to_s
    assert_equal "image/jpeg", blob.content_type
    assert_equal @photo, blob.download
  end

  test "from a page it takes the page's main picture, following redirects" do
    page = %(<html><head><meta content="/images/retrato.jpg" property="og:image"></head></html>)
    tool = answering(
      "https://commons.wikimedia.org/wiki/File:San_Martin.jpg" => ok("text/html", page),
      "https://commons.wikimedia.org/images/retrato.jpg" => redirect("https://upload.wikimedia.org/retrato.jpg"),
      "https://upload.wikimedia.org/retrato.jpg" => ok("image/jpeg", @photo))

    tool.call("url" => "https://commons.wikimedia.org/wiki/File:San_Martin.jpg")

    blob, caption = @draft.blocks.sole.files_with_labels.sole
    assert_equal "retrato.jpg", blob.filename.to_s
    assert_equal "", caption
  end

  test "a page with no main picture, or something that isn't a picture, adds nothing and tells Claude why" do
    tool = answering(
      "https://commons.wikimedia.org/wiki/Category:San_Martin" => ok("text/html", "<html></html>"),
      "https://example.com/acta.pdf" => ok("application/pdf", "%PDF"))

    error = assert_raises(Assistant::Tools::Error) { tool.call("url" => "https://commons.wikimedia.org/wiki/Category:San_Martin") }
    assert_match "a page with no main picture", error.message
    error = assert_raises(Assistant::Tools::Error) { tool.call("url" => "https://example.com/acta.pdf") }
    assert_match "isn't a JPEG, PNG, GIF or WebP picture", error.message
    assert_empty @draft.blocks
  end

  test "it only fetches from the public web" do
    tool = Assistant::Tools::AddPicture.new(@conversation)

    assert_match "isn't a web address", assert_raises(Assistant::Tools::Error) { tool.call("url" => "file:///etc/passwd") }.message
    assert_match "isn't on the public web", assert_raises(Assistant::Tools::Error) { tool.call("url" => "http://127.0.0.1/a.jpg") }.message
    assert_match "isn't on the public web", assert_raises(Assistant::Tools::Error) { tool.call("url" => "http://169.254.169.254/a.jpg") }.message
  end

  test "a picture over the limit, or an address that fails, adds nothing" do
    tool = answering(
      "https://example.com/big.jpg" => ok("image/jpeg", "x" * (Assistant::Tools::AddPicture::LIMIT + 1)),
      "https://example.com/gone.jpg" => Net::HTTPNotFound.new("1.1", "404", "Not Found"))

    assert_match "bigger than 5 MB", assert_raises(Assistant::Tools::Error) { tool.call("url" => "https://example.com/big.jpg") }.message
    assert_match "answered 404", assert_raises(Assistant::Tools::Error) { tool.call("url" => "https://example.com/gone.jpg") }.message
    assert_empty @draft.blocks
  end

  test "it goes before the block it's given" do
    first = @draft.blocks.create!(type: "Block::Text", content: "Hola")
    tool = answering("https://example.com/a.jpg" => ok("image/jpeg", @photo))

    tool.call("url" => "https://example.com/a.jpg", "before" => first.id.to_s)

    assert_equal %w[ picture text ], @draft.blocks.reload.map(&:type_key)
  end

  private
    # A tool that gets these responses by address, as if the hosts were on the public web.
    def answering(responses)
      Assistant::Tools::AddPicture.new(@conversation).tap do |tool|
        tool.define_singleton_method(:private_host?) { |_host| false }
        tool.define_singleton_method(:get) { |uri| responses.fetch(uri.to_s) }
      end
    end

    def ok(content_type, body)
      Net::HTTPOK.new("1.1", "200", "OK").tap do |response|
        response["content-type"] = content_type
        response.instance_variable_set(:@body, body)
        response.instance_variable_set(:@read, true)
      end
    end

    def redirect(location)
      Net::HTTPFound.new("1.1", "302", "Found").tap { |response| response["location"] = location }
    end
end
