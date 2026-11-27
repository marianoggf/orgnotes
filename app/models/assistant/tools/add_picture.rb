# Puts a picture from the web on the card: from an image's address, or from a page's, taking the page's main picture
# (its og:image, which Wikipedia, Wikimedia Commons and most news sites have). The app downloads it and keeps it, as
# if the user had uploaded it.
class Assistant::Tools::AddPicture
  LIMIT = 5.megabytes
  REDIRECTS = 3

  def initialize(conversation)
    @conversation = conversation
  end

  def definition
    {
      name: "add_picture",
      description: "Add a picture from the web to the card, as a picture block. Give the address of an image, or of a page whose main " \
        "picture is the one (a Wikipedia article or a Wikimedia Commons file page, say). Find it with web_search first. " \
        "Never add a link block in place of a picture they asked for.",
      input_schema: {
        type: "object", additionalProperties: false, required: %w[ url ],
        properties: {
          url: { type: "string" },
          caption: { type: "string", description: "What the picture shows, short and in Spanish, when it helps. Leave it out otherwise." },
          before: { type: "string", description: "The id of the block to put it before. Leave it out to add it at the end." }
        }
      }
    }
  end

  def call(input)
    draft = @conversation.draft
    before = @conversation.block(input["before"]) if input["before"].present?
    uri, response = image_at(input["url"].to_s.strip)

    blob = ActiveStorage::Blob.create_and_upload!(io: StringIO.new(response.body), content_type: response.content_type,
      filename: URI.decode_www_form_component(File.basename(uri.path)).presence || "foto")
    block = draft.blocks.create!(type: "Block::Picture", content: [ [ blob.id, input["caption"].to_s.strip ] ], files: [ blob ])
    block.move_to(before.position) if before
    @conversation.show_block(block, before: before, added: true)
    "Added. Its id is #{block.id}."
  end

  private
    # The image at the address, or the main picture of the page there: its URI and the response that holds it.
    def image_at(url, page: true)
      uri, response = fetch(url)

      if Assistant::Conversation::IMAGE_TYPES.include?(response.content_type)
        [ uri, response ]
      elsif page && response.content_type == "text/html" && (image = main_picture(response.body))
        image_at(URI.join(uri, image).to_s, page: false)
      elsif page && response.content_type == "text/html"
        raise Assistant::Tools::Error, "#{url} is a page with no main picture. Give the address of the image itself."
      else
        raise Assistant::Tools::Error, "#{url} isn't a JPEG, PNG, GIF or WebP picture."
      end
    rescue URI::Error
      raise Assistant::Tools::Error, "\"#{url}\" isn't a web address."
    end

    def main_picture(html)
      Nokogiri::HTML(html).at_css('meta[property="og:image"], meta[name="og:image"]')&.[]("content").presence
    end

    def fetch(url, redirects: REDIRECTS)
      uri = URI.parse(url)
      raise Assistant::Tools::Error, "\"#{url}\" isn't a web address." unless uri.is_a?(URI::HTTP) && uri.host.present?
      raise Assistant::Tools::Error, "#{uri.host} isn't on the public web." if private_host?(uri.host)

      response = get(uri)
      case response
      when Net::HTTPRedirection
        raise Assistant::Tools::Error, "#{url} sends elsewhere too many times." if redirects.zero?

        fetch(URI.join(uri, response["location"]).to_s, redirects: redirects - 1)
      when Net::HTTPSuccess
        raise Assistant::Tools::Error, "The picture at #{url} is bigger than 5 MB." if response.body.to_s.bytesize > LIMIT

        [ uri, response ]
      else
        raise Assistant::Tools::Error, "#{url} answered #{response.code}."
      end
    end

    def get(uri)
      Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: 5, read_timeout: 15) do |http|
        http.get(uri.request_uri, "User-Agent" => "Empresas/1.0", "Accept" => "image/*, text/html")
      end
    rescue SocketError, Timeout::Error, OpenSSL::SSL::SSLError, SystemCallError
      raise Assistant::Tools::Error, "Couldn't reach #{uri.host}."
    end

    # So a page can't make the app fetch from its own machine or network.
    def private_host?(host)
      addresses = Resolv.getaddresses(host)
      addresses.empty? || addresses.any? do |address|
        ip = IPAddr.new(address)
        ip.private? || ip.loopback? || ip.link_local? || address == "0.0.0.0"
      end
    end
end
