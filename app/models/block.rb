# A part of a topic. One subclass per type (single-table inheritance), its content in a jsonb column.
# Each type keeps its content in one of these shapes, the first five the prototype's:
#   text   a string
#   items  a list of strings (list, link)
#   todos  [done, text] pairs
#   rows   [first, second] pairs of strings (people, event, number, place)
#   files  [blob_id, label] pairs, for the files attached (picture and its caption, document and audio and their
#          name, video)
#   script a narrated video's scenes and its voice (Block::Animation), which only "Hacer un video" makes
class Block < ApplicationRecord
  include Positionable

  # In the order the card form offers them.
  TYPES = %w[text list todo people event link number picture video audio document place].freeze
  # Types the form doesn't offer, since only the app makes them: a card's narrated video (decision 92).
  MADE = %w[animation].freeze

  class_attribute :shape
  # A picture, a video or an audio block holds one file, shown across the card (decision 44).
  class_attribute :one_file, default: false
  # A document's or an audio's files are labelled with their names; a picture's caption and a video's label start empty.
  class_attribute :named_files, default: false

  belongs_to :topic
  # Only pictures, videos, audios and documents have files.
  has_many_attached :files

  validates :type, inclusion: { in: (TYPES + MADE).map { |key| "Block::#{key.camelize}" } }
  validate :content_has_its_shape

  after_initialize :start_empty, if: :new_record?
  before_create :place_last, unless: :position?

  def self.class_for(key)
    "Block::#{key.to_s.camelize}".constantize if TYPES.include?(key.to_s)
  end

  # A block for each of the uploads, in order, for a type that holds one file; files of the wrong kind are skipped.
  def self.create_one_per_file(topic, uploads)
    Array(uploads).compact_blank.filter_map do |upload|
      block = new(topic: topic)
      block.new_files = [ upload ]
      block.tap(&:save!) if block.files.attached?
    end
  end

  # One block with all of the uploads, for a type that holds several files; none when no file is of its kind.
  def self.create_with_files(topic, uploads)
    block = new(topic: topic)
    block.new_files = uploads
    block.files.attached? ? [ block.tap(&:save!) ] : []
  end

  # Blocks at the end of `topic` for files already stored, as the form makes them and in their order: one for each
  # picture, each video and each audio, and one with all the documents, each named after its file, where the first of
  # them comes.
  def self.create_from_blobs(topic, blobs)
    documents = blobs.reject { |blob| blob.image? || blob.video? || blob.audio? }
    blobs.each do |blob|
      if blob.image? then Block::Picture.create!(topic: topic, content: [ [ blob.id, "" ] ], files: [ blob ])
      elsif blob.video? then Block::Video.create!(topic: topic, content: [ [ blob.id, "" ] ], files: [ blob ])
      elsif blob.audio? then Block::Audio.create!(topic: topic, content: [ [ blob.id, blob.filename.to_s ] ], files: [ blob ])
      elsif blob == documents.first then Block::Document.create!(topic: topic, content: documents.map { |document| [ document.id, document.filename.to_s ] }, files: documents)
      end
    end
  end

  # Blocks just added at the end, moved to stand together from `position` on, in order: the + between two parts
  # puts them there.
  def self.insert_at(blocks, position)
    blocks.each.with_index(position.to_i) { |block, at| block.move_to(at) }
  end

  # The block after it on the card, if any.
  def following
    siblings.where("position > ?", position).ordered.first
  end

  def type_key
    self.class.name.demodulize.underscore
  end

  # A file block's files with their labels, in order: [blob, label] pairs.
  def files_with_labels
    blobs = files.blobs.index_by(&:id)
    content.filter_map { |blob_id, label| [ blobs[blob_id], label ] if blobs[blob_id] }
  end

  # What its audios and videos say, for the ones that were transcribed (Transcript, decision 134): [name, text]
  # pairs. The transcript is the file's own, so it isn't in the content.
  def transcripts
    return [] unless shape == :files

    files_with_labels.filter_map { |blob, label| [ label.presence || blob.filename.to_s, Transcript.read(blob) ] if Transcript.read(blob) }
  end

  def plain_text
    case shape
    when :text then content
    when :items then content.join("\n")
    when :todos then content.map(&:last).join("\n")
    when :rows then content.map { |row| line_of(*row) }.join("\n")
    when :files then content.map(&:last).compact_blank.join("\n")
    when :script then content["scenes"].map { |scene| scene["says"] }.join("\n")
    end
  end

  # What the card form sends for a block with lines: one hash per line, with its text (and done, for a todo),
  # or its first and second values.
  def lines=(lines)
    lines = lines.respond_to?(:values) ? lines.values : Array(lines)
    self.content = lines.map do |line|
      case shape
      when :items then line[:text].to_s
      when :todos then [ ActiveModel::Type::Boolean.new.cast(line[:done]) || false, line[:text].to_s ]
      when :rows then [ line[:first].to_s, line[:second].to_s ]
      end
    end
  end

  # Files uploaded on the card form, added after the ones it has. A document or an audio is labelled with its file
  # name; files of the wrong kind (a PDF in pictures) are skipped. The kind comes from the file itself, as Active
  # Storage tells it, since a browser may send none for a file it doesn't know, like a WhatsApp voice note (.opus).
  def new_files=(uploads)
    Array(uploads).compact_blank.each do |upload|
      next unless accepts?(content_type_of(upload))

      blob = ActiveStorage::Blob.create_and_upload!(io: upload, filename: upload.original_filename, content_type: upload.content_type)
      files.attach(blob)
      self.content = content + [ [ blob.id, named_files? ? upload.original_filename.to_s : "" ] ]
    end
  end

  # The block the way the assistant reads it: its type and its content as text, items, todos, rows or files, and
  # what its audios and videos say when they were transcribed.
  def to_assistant
    case shape
    when :text then { type: type_key, text: content }
    when :items then { type: type_key, items: content }
    when :todos then { type: type_key, todos: content.map { |done, text| { text: text, done: done } } }
    when :rows then { type: type_key, rows: content.map { |first, second| { first: first, second: second } } }
    when :files
      said = transcripts.map { |name, text| { file: name, says: text } }
      { type: type_key, files: files_with_labels.map { |blob, label| label.presence || blob.filename.to_s }, **(said.any? ? { transcripts: said } : {}) }
    when :script then { type: type_key, says: content["scenes"].map { |scene| scene["says"] } }
    end
  end

  # Content the assistant wrote, in the field that matches the shape, tidied up. Files can't be written.
  def assistant_content=(input)
    self.content =
      case shape
      when :text then input["text"].to_s.strip
      when :items then Array(input["items"]).map { |item| item.to_s.strip }.compact_blank
      when :todos then Array(input["todos"]).map { |todo| [ todo["done"] == true, todo["text"].to_s.strip ] }.reject { |_done, text| text.empty? }
      when :rows then Array(input["rows"]).map { |row| [ row["first"].to_s.strip, row["second"].to_s.strip ] }.reject { |row| row.all?(&:empty?) }
      else raise ArgumentError, "#{type_key} blocks can't be written"
      end
  end

  # What a card and its versions keep of it: its type, and its content without empty lines.
  def to_version
    { "type" => type, "content" => shape.in?(%i[text files script]) ? content : content.reject { |line| blank_line?(line) } }
  end

  # Makes a block again in `topic` from what `to_version` kept, with the files it names.
  def self.rebuild(kept, topic:, position:)
    from_version(kept, topic: topic, position: position).tap(&:save!)
  end

  # A block, not saved, from what `to_version` kept, with the files it names.
  def self.from_version(kept, **attributes)
    type = kept["type"].constantize
    files = ActiveStorage::Blob.where(id: type.blob_ids_in(kept["content"]))
    type.new(content: kept["content"], files: files, **attributes)
  end

  # The files a block's content names, which a version brings back with it.
  def self.blob_ids_in(content)
    shape == :files ? content.map(&:first) : []
  end

  # A copy in another topic, for editing a saved one. It shares the files: a blob is only purged once nothing
  # is attached to it.
  def copy_to(topic)
    topic.blocks.create!(type: type, position: position, content: content, files: files.blobs)
  end

  # Its lines on one line, for the organization's list.
  def peek
    plain_text.lines.map(&:chomp).compact_blank.join(" · ")
  end

  def empty?
    case shape
    when :text then content.strip.empty?
    when :files then content.empty?
    when :script then content["scenes"].blank?
    else content.all? { |line| blank_line?(line) }
    end
  end

  private
    def blank_line?(line)
      Array(line).none? { |value| value.is_a?(String) && value.strip.present? }
    end

    # Which uploads a file block takes. Blocks without files take none.
    def accepts?(content_type)
      false
    end

    def content_type_of(upload)
      Marcel::MimeType.for(upload, name: upload.original_filename, declared_type: upload.content_type).tap { upload.rewind }
    end

    def siblings
      Block.where(topic_id: topic_id)
    end

    def start_empty
      self.content = { text: "", script: { "scenes" => [] } }.fetch(shape, []) if content.nil?
    end

    # How a row reads as text: the two values with a comma between them. Each row type may say otherwise.
    def line_of(first, second)
      [ first, second ].compact_blank.join(", ")
    end

    def content_has_its_shape
      errors.add(:content, :invalid) unless shape && content_valid?
    end

    def content_valid?
      case shape
      when :text then content.is_a?(String)
      when :items then content.is_a?(Array) && content.all?(String)
      when :todos then pairs?(content) { |done, text| [ true, false ].include?(done) && text.is_a?(String) }
      when :rows then pairs?(content) { |first, second| first.is_a?(String) && second.is_a?(String) }
      when :files then pairs?(content) { |blob_id, label| attached_blob_ids.include?(blob_id) && label.is_a?(String) }
      when :script then content.is_a?(Hash) && content["scenes"].is_a?(Array) && (self.class.blob_ids_in(content) - attached_blob_ids).empty?
      end
    end

    def pairs?(value, &valid)
      value.is_a?(Array) && value.all? { |pair| pair.is_a?(Array) && pair.size == 2 && valid.call(*pair) }
    end

    def attached_blob_ids
      files.attachments.map(&:blob_id)
    end
end
