# What Claude is given of a card's files to write its video's script (decision 91), so the video tells what's in them
# and not only their names: its PDFs and its pictures as they are, and its Word (.docx) and text files as their text.
# Each goes after a line saying which it is, a picture by its number in the list of the card's pictures.
#
# The documents go first, then the pictures, each in the card's order. A file Claude can't read stays out, and Claude
# has only its name, from the card: a video, an audio, an old .doc, a spreadsheet; a picture bigger than Claude takes;
# one that isn't in storage; and those past what one video may carry (BUDGET, PDFS, PICTURES).
class Topic::Animation::Files
  # How much of a card's files goes to Claude for one video: what one request takes.
  BUDGET = 20.megabytes
  # How much of that may be PDFs. Claude reads a PDF page by page, as text and as a picture, so it's what costs:
  # some 140 scanned pages fit here.
  PDFS = 10.megabytes
  # How many pictures: past twenty in one request, Claude takes only small ones.
  PICTURES = 20
  # How much of a Word or text file's text, in characters.
  TEXT = 60_000
  WORD = "application/vnd.openxmlformats-officedocument.wordprocessingml.document".freeze

  def initialize(topic, pictures)
    @topic = topic
    @pictures = pictures
  end

  # The blocks for Claude's message: each file it can read, after its line.
  def content
    @left, @pdfs = BUDGET, PDFS
    listed.flat_map do |line, blob|
      block = read(blob) or next []
      [ { type: "text", text: line }, block ]
    end
  end

  private
    def listed
      documents = @topic.blocks.grep(Block::Document).flat_map(&:files_with_labels).map do |blob, label|
        name = blob.filename.to_s
        [ label.blank? || label == name ? "Document \"#{name}\":" : "Document \"#{label}\" (#{name}):", blob ]
      end
      pictures = @pictures.first(PICTURES).each.with_index(1).map { |blob, number| [ "Picture #{number}, \"#{blob.filename}\":", blob ] }
      documents + pictures
    end

    # The file as a block for Claude, or nothing when it can't be read.
    def read(blob)
      type = blob.content_type.to_s
      if Assistant::Conversation::IMAGE_TYPES.include?(type) then picture(blob)
      elsif type == "application/pdf" then pdf(blob)
      elsif type == WORD then written(word_text(blob.download))
      elsif type.start_with?("text/") then written(blob.download.force_encoding(Encoding::UTF_8).scrub)
      end
    rescue ActiveStorage::FileNotFoundError, Zlib::Error => error
      Rails.logger.warn("#{blob.filename} couldn't be read for the video of topic #{@topic.id}: #{error.class}")
      nil
    end

    def picture(blob)
      as_it_is("image", blob) if blob.byte_size <= [ Assistant::Conversation::LIMITS.fetch("image"), @left ].min
    end

    def pdf(blob)
      return if blob.byte_size > [ @pdfs, @left ].min

      as_it_is("document", blob).tap { @pdfs -= blob.byte_size }
    end

    def as_it_is(kind, blob)
      data = Base64.strict_encode64(blob.download)
      @left -= blob.byte_size
      { type: kind, source: { type: "base64", media_type: blob.content_type, data: data } }
    end

    def written(text)
      text = text.to_s.truncate(TEXT)
      return if text.blank? || text.bytesize > @left

      @left -= text.bytesize
      { type: "text", text: text }
    end

    # A .docx is a zip, with what it says in word/document.xml: its paragraphs, one per line, without the markup.
    def word_text(data)
      xml = unzipped(data, "word/document.xml") or return
      text = xml.force_encoding(Encoding::UTF_8).scrub.gsub(%r{</w:p>}, "\n").gsub(%r{<w:(tab|br)\b[^>]*/>}, " ").gsub(/<[^>]+>/, "")
      CGI.unescapeHTML(text).gsub(/\n{3,}/, "\n\n").strip
    end

    # One file out of a zip, by its name: found in the zip's directory, at its end, and inflated when it's deflated.
    # Nothing when the zip is cut short or isn't one.
    def unzipped(data, name)
      data = data.b
      ending = data.rindex("PK\x05\x06".b) or return
      entries, at = data[ending + 10, 2].to_s.unpack1("v"), data[ending + 16, 4].to_s.unpack1("V")
      entries.to_i.times do
        entry = data[at.to_i, 46].to_s
        return unless entry.bytesize == 46 && entry.start_with?("PK\x01\x02".b)

        method, size = entry[10, 2].unpack1("v"), entry[20, 4].unpack1("V")
        name_size, extra_size, comment_size = entry[28, 6].unpack("vvv")
        if data[at + 46, name_size] == name.b
          start = entry[42, 4].unpack1("V")
          header = data[start, 30].to_s
          return unless header.bytesize == 30

          body = data[start + 30 + header[26, 4].unpack("vv").sum, size].to_s
          return method == 8 ? Zlib::Inflate.new(-Zlib::MAX_WBITS).inflate(body) : body
        end
        at += 46 + name_size + extra_size + comment_size
      end
      nil
    end
end
