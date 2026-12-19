# Every company's cards in one CSV, one row per card, for anyone to take the information out of the app and open it
# in Excel, Sheets or Numbers (decision 62). A card's parts go in one cell, in order, as text; pictures, videos, audios
# and documents stay out of it, and a card's narrated video (decision 92) goes as what its voice says. UTF-8 with a BOM,
# so Excel shows accents.
#
# With `files`, it's a zip instead (decision 91): that CSV, and beside it the pictures, videos, audios and documents
# of those same cards, in a folder per company and, inside, one per card. Only what the user sees in the app, so it's
# theirs to take; it isn't the backup, which holds the whole database. Made with rubyzip, which marks names as UTF-8.
#
# It follows the database: a new block type, or a change to what a block holds, changes how it reads here too.
class Organization::Export
  COLUMNS = %w[company kind title content created updated created_by edited_by].freeze
  # The parts that read as text, and how: of an audio or a video, what it says when it was transcribed (decision
  # 134), after its name. The rest (pictures, documents, a recording nobody transcribed) stay out.
  TEXT = {
    "text" => ->(block) { block.plain_text },
    "list" => ->(block) { block.content.map { |item| "• #{item}" }.join("\n") },
    "todo" => ->(block) { block.content.map { |done, text| "#{done ? "☑" : "☐"} #{text}" }.join("\n") },
    "people" => ->(block) { block.plain_text },
    "event" => ->(block) { block.plain_text },
    "link" => ->(block) { block.plain_text },
    "number" => ->(block) { block.plain_text },
    "place" => ->(block) { block.plain_text },
    "animation" => ->(block) { block.plain_text },
    "audio" => ->(block) { block.transcripts.map { |name, text| "#{name}: #{text}" }.join("\n") },
    "video" => ->(block) { block.transcripts.map { |name, text| "#{name}: #{text}" }.join("\n") }
  }.freeze
  SKIPPED = %w[picture document].freeze

  # A card's parts, in order, as text: what its content cell holds, and what "Compartir por WhatsApp" sends (MAR-95).
  def self.text_of(topic)
    topic.blocks.filter_map { |block| TEXT[block.type_key]&.call(block).presence }.join("\n\n")
  end

  def initialize(user, files: false)
    @user = user
    @files = files
  end

  def filename
    "affari-ferrari-#{Date.current.iso8601}.#{@files ? "zip" : "csv"}"
  end

  def content_type
    @files ? "application/zip" : "text/csv; charset=utf-8"
  end

  def data
    @files ? to_zip : to_csv
  end

  def to_csv
    "﻿" + ([ headers ] + rows).map { |row| line(row) }.join
  end

  # The CSV and every file of the cards, written straight into the zip. Pictures, videos and audios are compressed already,
  # so nothing is gained by squeezing them again.
  def to_zip
    Zip::OutputStream.write_buffer do |zip|
      zip.put_next_entry(I18n.t("exports.cards_file"))
      zip.write(to_csv)
      files.each do |path, blob|
        zip.put_next_entry(path, nil, nil, Zip::Entry::STORED)
        blob.download { |chunk| zip.write(chunk) }
      end
    end.string
  end

  private
    def headers
      COLUMNS.map { |key| I18n.t("exports.columns.#{key}") }
    end

    def rows
      Organization.alphabetically.flat_map do |organization|
        topics_of(organization).includes(:kind, :creator, :blocks, versions: :user).map do |topic|
          [ organization.name, topic.kind.name, topic.title, self.class.text_of(topic),
            topic.created_at.to_date.iso8601, topic.updated_at.to_date.iso8601, topic.creator&.name, topic.editor&.name ]
        end
      end
    end

    # The cards the user sees, as on the company's page.
    def topics_of(organization)
      organization.topics.saved.visible_to(@user).ordered
    end

    def line(fields)
      fields.map { |field| %("#{field.to_s.gsub('"', '""')}") }.join(",") + "\r\n"
    end

    # [path inside the zip, blob] for every file of every card: company/card/file. Two cards with one title, or two
    # files with one name, get "(2)" so neither is lost.
    def files
      taken = Set.new
      Organization.alphabetically.flat_map do |organization|
        topics_of(organization).includes(blocks: { files_attachments: :blob }).flat_map do |topic|
          card = free(taken, name(organization.name), name(topic.title.presence || I18n.t("untitled")))
          stored(topic).map { |blob| [ free(taken, card, name(blob.filename.to_s)), blob ] }
        end
      end
    end

    # A card's files that are still in storage: one that is gone is left out, so it doesn't stop the download.
    def stored(topic)
      topic.blocks.select { |block| block.shape == :files }.flat_map(&:files_with_labels).map(&:first)
        .select { |blob| blob.service.exist?(blob.key) }
    end

    # A name that is safe as a folder or a file on any computer.
    def name(text)
      ActiveStorage::Filename.new(text.to_s.strip.sub(/\.+\z/, "")).sanitized.presence || I18n.t("untitled")
    end

    # folder/name, or "folder/name (2)" when that one is taken, whatever its case.
    def free(taken, *parts)
      path = File.join(*parts)
      extension = File.extname(path)
      base = path.delete_suffix(extension)
      number = 1
      path = "#{base} (#{number += 1})#{extension}" until taken.add?(path.downcase)
      path
    end
end
