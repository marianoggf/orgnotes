# Every company's cards in one CSV, one row per card, for anyone to take the information out of the app and open it
# in Excel, Sheets or Numbers (decision 62). A card's parts go in one cell, in order, as text; pictures, videos and
# documents stay out, and a card's narrated video (decision 87) goes as what its voice says. UTF-8 with a BOM, so
# Excel shows accents.
#
# It follows the database: a new block type, or a change to what a block holds, changes how it reads here too.
class Organization::Export
  COLUMNS = %w[company kind title content created updated created_by edited_by].freeze
  # The parts that read as text, and how; the rest (pictures, videos, documents) stay out.
  TEXT = {
    "text" => ->(block) { block.plain_text },
    "list" => ->(block) { block.content.map { |item| "• #{item}" }.join("\n") },
    "todo" => ->(block) { block.content.map { |done, text| "#{done ? "☑" : "☐"} #{text}" }.join("\n") },
    "people" => ->(block) { block.plain_text },
    "event" => ->(block) { block.plain_text },
    "link" => ->(block) { block.plain_text },
    "number" => ->(block) { block.plain_text },
    "place" => ->(block) { block.plain_text },
    "animation" => ->(block) { block.plain_text }
  }.freeze
  SKIPPED = %w[picture video document].freeze

  def initialize(user)
    @user = user
  end

  def filename
    "affari-ferrari-#{Date.current.iso8601}.csv"
  end

  def to_csv
    "﻿" + ([ headers ] + rows).map { |row| line(row) }.join
  end

  private
    def headers
      COLUMNS.map { |key| I18n.t("exports.columns.#{key}") }
    end

    def rows
      Organization.alphabetically.flat_map do |organization|
        organization.topics.saved.visible_to(@user).ordered.includes(:kind, :creator, :blocks, versions: :user).map do |topic|
          [ organization.name, topic.kind.name, topic.title, content_of(topic),
            topic.created_at.to_date.iso8601, topic.updated_at.to_date.iso8601, topic.creator&.name, topic.editor&.name ]
        end
      end
    end

    def content_of(topic)
      topic.blocks.filter_map { |block| TEXT[block.type_key]&.call(block).presence }.join("\n\n")
    end

    def line(fields)
      fields.map { |field| %("#{field.to_s.gsub('"', '""')}") }.join(",") + "\r\n"
    end
end
