# What a card's video says and shows (decision 92): 3 to 8 scenes, each one of TECHNIQUES, a fixed animated template
# that Claude only picks and fills in with what the card says. Claude writes it to SCHEMA; `errors` says in English
# what's wrong with it, for Claude to write it again, since a schema can't say it all (how many, how long, which
# picture). A photo scene names the card's picture by its number in the list Claude is given, and is kept with the
# picture's file id instead.
class Topic::Animation::Script
  class Invalid < StandardError; end

  SCENES = 3..8
  # How long what the voice says may be, in characters: a scene's sentence, and all of them, about a minute.
  SAYS = 220
  TOTAL = 1000

  # The techniques, with what each shows: a field is a string up to that many characters, or a list of strings or of
  # pairs, from and up to that many.
  TECHNIQUES = {
    "cover" => { about: "the opening: the card's title big, and a short line under it", fields: { "title" => 60, "subtitle" => 90 } },
    "phrase" => { about: "one sentence typed on screen, word by word: a key fact or a quote", fields: { "text" => 140 } },
    "list" => { about: "items that come in one after the other, each ticked as it comes", fields: { "items" => [ 2..6, 60 ] } },
    "people" => { about: "people in rows, each with their initials, name and role", fields: { "rows" => [ 1..5, { "name" => 40, "role" => 50 } ] } },
    "timeline" => { about: "dates on a line, one after the other, each with what happened or is due", fields: { "rows" => [ 2..6, { "date" => 20, "text" => 60 } ] } },
    "number" => { about: "a figure that counts up to its value, with what it measures", fields: { "value" => 16, "label" => 60 } },
    "photo" => { about: "one of the card's pictures, whole, slowly coming closer, with a caption", fields: { "picture" => :picture, "caption" => 80 } },
    "place" => { about: "a pin dropping on a drawn map, with the place's name and address", fields: { "name" => 50, "address" => 90 } },
    "closing" => { about: "the last scene: a short thank you for watching", fields: { "text" => 90 } }
  }.freeze

  def self.schema
    {
      type: "object", additionalProperties: false, required: [ "scenes" ],
      properties: { scenes: { type: "array", items: { anyOf: TECHNIQUES.map { |key, technique| scene_schema(key, technique[:fields]) } } } }
    }
  end

  def self.scene_schema(key, fields)
    properties = { "technique" => { type: "string", enum: [ key ] }, "says" => { type: "string" } }
    fields.each { |name, limit| properties[name] = field_schema(limit) }
    { type: "object", additionalProperties: false, required: properties.keys, properties: properties }
  end

  def self.field_schema(limit)
    case limit
    when Integer then { type: "string" }
    when :picture then { type: "integer" }
    when Array
      item = limit.last
      { type: "array", items: item.is_a?(Hash) ? scene_schema_pairs(item) : { type: "string" } }
    end
  end

  def self.scene_schema_pairs(fields)
    { type: "object", additionalProperties: false, required: fields.keys, properties: fields.transform_values { { type: "string" } } }
  end

  # How the techniques read for Claude, one per line.
  def self.described
    TECHNIQUES.map { |key, technique| "- #{key}: #{technique[:about]}. Fields: #{technique[:fields].keys.join(", ")}." }.join("\n")
  end

  attr_reader :scenes

  # `pictures` are the card's picture files, in order: the photo scenes' numbers count them from 1.
  def initialize(written, pictures: [])
    @scenes = Array(written.is_a?(Hash) ? written["scenes"] : nil).map { |scene| scene.is_a?(Hash) ? scene.dup : {} }
    @pictures = pictures
  end

  def errors
    errors = []
    errors << "Write #{SCENES.min} to #{SCENES.max} scenes; there are #{scenes.size}." unless SCENES.cover?(scenes.size)
    scenes.each.with_index(1) { |scene, number| errors.concat(errors_of(scene).map { |error| "Scene #{number}: #{error}" }) }
    total = scenes.sum { |scene| scene["says"].to_s.size }
    errors << "Everything the voice says is #{total} characters; it must be #{TOTAL} at most." if total > TOTAL
    errors
  end

  def valid?
    errors.none?
  end

  # The sentences the voice says, one per scene.
  def says
    scenes.map { |scene| scene["says"].to_s.strip }
  end

  # The script as the video keeps it: each photo with its picture's file id, and each scene with when it starts and
  # how long it lasts (`timings`, [start, length] pairs in seconds).
  def kept(timings)
    kept = scenes.zip(timings).map do |scene, (start, length)|
      scene = scene.merge("says" => scene["says"].to_s.strip, "start" => start, "length" => length)
      scene["technique"] == "photo" ? scene.merge("picture" => @pictures[scene["picture"] - 1].id) : scene
    end
    { "scenes" => kept, "length" => timings.sum { |_start, length| length }.round(3) }
  end

  private
    def errors_of(scene)
      technique = TECHNIQUES[scene["technique"]] or return [ "\"#{scene["technique"]}\" isn't a technique. The techniques: #{TECHNIQUES.keys.join(", ")}." ]
      errors = []
      errors << "\"says\" is empty." if scene["says"].to_s.strip.empty?
      errors << "\"says\" is #{scene["says"].size} characters; #{SAYS} at most." if scene["says"].to_s.size > SAYS
      technique[:fields].each { |name, limit| errors.concat(field_errors(name, scene[name], limit)) }
      errors
    end

    def field_errors(name, value, limit)
      case limit
      when Integer then text_errors(name, value, limit)
      when :picture
        @pictures.size.positive? && value.is_a?(Integer) && value.between?(1, @pictures.size) ? [] :
          [ "\"#{name}\" must be the number of one of the card's #{@pictures.size} pictures." ]
      when Array
        count, item = limit
        items = Array(value)
        errors = count.cover?(items.size) ? [] : [ "\"#{name}\" must have #{count.min} to #{count.max} entries; it has #{items.size}." ]
        items.each do |entry|
          if item.is_a?(Hash)
            item.each { |key, length| errors.concat(text_errors("#{name} #{key}", entry.is_a?(Hash) ? entry[key] : nil, length)) }
          else
            errors.concat(text_errors(name, entry, item))
          end
        end
        errors
      end
    end

    def text_errors(name, value, length)
      if value.to_s.strip.empty? then [ "\"#{name}\" is empty." ]
      elsif value.to_s.size > length then [ "\"#{name}\" is #{value.to_s.size} characters; #{length} at most." ]
      else []
      end
    end
end
