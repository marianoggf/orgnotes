# A part of a topic. One subclass per type (single-table inheritance), its content in a jsonb column.
# Each type keeps its content in one of five shapes, the prototype's:
#   text   a string
#   items  a list of strings (list, link)
#   todos  [done, text] pairs
#   rows   [first, second] pairs of strings (people, event, number, place)
#   files  [blob_id, label] pairs, for the files attached (picture and its caption, document and its name, video)
class Block < ApplicationRecord
  include Positionable

  # In the order the card form offers them.
  TYPES = %w[text list todo people event link number picture video document place].freeze

  class_attribute :shape

  belongs_to :topic
  # Only pictures, videos and documents have files.
  has_many_attached :files

  validates :type, inclusion: { in: TYPES.map { |key| "Block::#{key.camelize}" } }
  validate :content_has_its_shape

  after_initialize :start_empty, if: :new_record?
  before_create :place_last, unless: :position?

  def self.class_for(key)
    "Block::#{key.to_s.camelize}".constantize if TYPES.include?(key.to_s)
  end

  def type_key
    self.class.name.demodulize.underscore
  end

  def to_partial_path
    "blocks/#{type_key}"
  end

  def plain_text
    case shape
    when :text then content
    when :items then content.join("\n")
    when :todos then content.map(&:last).join("\n")
    when :rows then content.map { |row| line_of(*row) }.join("\n")
    when :files then content.map(&:last).compact_blank.join("\n")
    end
  end

  # Its lines on one line, for the organization's list.
  def peek
    plain_text.lines.map(&:chomp).compact_blank.join(" · ")
  end

  def empty?
    case shape
    when :text then content.strip.empty?
    when :files then content.empty?
    else content.none? { |line| Array(line).any? { |value| value.is_a?(String) && value.strip.present? } }
    end
  end

  private
    def siblings
      Block.where(topic_id: topic_id)
    end

    def start_empty
      self.content = shape == :text ? "" : [] if content.nil?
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
      end
    end

    def pairs?(value, &valid)
      value.is_a?(Array) && value.all? { |pair| pair.is_a?(Array) && pair.size == 2 && valid.call(*pair) }
    end

    def attached_blob_ids
      @attached_blob_ids ||= files.attachments.map(&:blob_id)
    end
end
