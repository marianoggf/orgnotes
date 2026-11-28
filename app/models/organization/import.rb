# Loads organizations from a folder in the prototype's seed format:
#
#   <folder>/empresas/<slug>/<slug>.md
#
# Each md has a json block under "## Empresa" (the organization) and one json block per entry under
# "## Entradas", in order. File paths in them are relative to the md ("archivos/…"). An entry's "kind" names its
# card's kind (General when it names none).
#
# It's safe to run again: an organization already there (by slug) keeps its details, and an entry already
# there (by title) is left as it is; only what's missing is added, at the end. A file that's named but
# missing, or a kind that isn't in the app, stops everything before anything is loaded.
class Organization::Import
  class MissingFile < StandardError; end
  class UnknownKind < StandardError; end

  JSON_BLOCK = /```json\n(.*?)\n```/m
  PART_TYPES = { "date" => "event", "doc" => "document" }

  Result = Struct.new(:organizations, :topics, :blocks, :files, :skipped) do
    def to_s
      "#{organizations} organizations, #{topics} topics, #{blocks} blocks and #{files} files loaded; " \
        "#{skipped} topics were already there"
    end
  end

  def initialize(folder)
    @folder = Pathname(folder).expand_path
  end

  def run
    sources = Pathname.glob(@folder.join("empresas/*/*.md")).select { |md| md.basename(".md").to_s == md.dirname.basename.to_s }
    companies = sources.sort.map { |md| read(md) }
    companies.each { |company| check_files(company) }
    companies.each { |company| check_kinds(company) }

    Result.new(0, 0, 0, 0, 0).tap do |result|
      companies.sort_by { |company| company["name"].downcase }.each { |company| load_company(company, result) }
    end
  end

  private
    def read(md)
      head, _, rest = md.read.partition("\n## Entradas")
      company = JSON.parse(head.split("\n## Empresa", 2).last[JSON_BLOCK, 1])
      raise ArgumentError, "#{md}: its id is #{company["id"]}, its folder #{md.dirname.basename}" unless company["id"] == md.dirname.basename.to_s

      company.merge("folder" => md.dirname, "entries" => rest.scan(JSON_BLOCK).map { |(json)| JSON.parse(json) })
    end

    def check_files(company)
      paths = [ company["cover"], company["logo"] ] + company["entries"].flat_map { |entry| entry["parts"].flat_map { |part| file_paths(part) } }
      paths.compact.each do |path|
        raise MissingFile, "#{company["folder"].join(path)} is missing" unless company["folder"].join(path).file?
      end
    end

    def check_kinds(company)
      company["entries"].filter_map { |entry| entry["kind"] }.uniq.each do |name|
        raise UnknownKind, "#{company["folder"]}: there's no kind called #{name}" unless kinds[name]
      end
    end

    def kinds
      @kinds ||= Kind.all.index_by(&:name)
    end

    def file_paths(part)
      case part["t"]
      when "picture", "video", "doc" then part["v"].map { |file| Array(file).first }
      else []
      end
    end

    def load_company(company, result)
      Organization.transaction do
        organization = Organization.find_by(slug: company["id"]) || create_organization(company, result)

        company["entries"].each do |entry|
          if organization.topics.exists?(title: entry["name"])
            result.skipped += 1
          else
            load_entry(organization, entry, company["folder"], result)
          end
        end
      end
    end

    def create_organization(company, result)
      updated = noon_of(company["updated"])
      organization = Organization.new(
        slug: company["id"], name: company["name"], initials: company["initials"].to_s,
        tagline: company["tagline"].to_s, subtitle: company["subtitle"].to_s, badge: company["badge"].to_s,
        industry: company["industry"].to_s, city: company["hq"].to_s, founded: company["founded"],
        employees: company["employees"], stage: company["stage"].to_s, website: company["website"].to_s,
        tags: Array(company["tags"]), cuit: company["cuit"].to_s, legal_name: company["legalName"].to_s,
        address: company["address"].to_s, created_at: updated, updated_at: updated
      )
      organization.cover.attach(upload(company["folder"].join(company["cover"]))) if company["cover"]
      organization.logo.attach(upload(company["folder"].join(company["logo"]))) if company["logo"]
      organization.save!
      result.organizations += 1
      result.files += [ company["cover"], company["logo"] ].compact.size
      organization
    end

    def load_entry(organization, entry, folder, result)
      updated = noon_of(entry["updated"])
      topic = organization.topics.create!(
        title: entry["name"].to_s, kind: kinds[entry["kind"]] || Kind.ordered.first, draft: false, position: organization.topics.saved.maximum(:position).to_i + 1,
        created_at: updated, updated_at: updated
      )
      blocks_of(entry["parts"]).each.with_index(1) do |(type, value), position|
        block = type.new(topic: topic, position: position)
        if block.shape == :files
          block.content = value.map do |file|
            path, label = Array(file)
            blob = ActiveStorage::Blob.create_and_upload!(**upload(folder.join(path)))
            block.files.attach(blob)
            result.files += 1
            [ blob.id, label.to_s ]
          end
        else
          block.content = value
        end
        block.save!
        result.blocks += 1
      end
      result.topics += 1
    end

    # Each part's block type and content. A part with several pictures or videos becomes one block for each, since
    # such a block holds one file.
    def blocks_of(parts)
      parts.flat_map do |part|
        type = Block.class_for(PART_TYPES.fetch(part["t"], part["t"]))
        type.one_file? ? part["v"].map { |file| [ type, [ file ] ] } : [ [ type, part["v"] ] ]
      end
    end

    def upload(path)
      { io: path.open, filename: path.basename.to_s }
    end

    # The seed has days; they're kept as noon in the app's time zone, so the day never shifts.
    def noon_of(day)
      day.present? ? Date.parse(day).in_time_zone.change(hour: 12) : Time.current
    end
end
