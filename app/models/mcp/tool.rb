# What the connector's tools share: who's calling, since they read and change only the cards that user sees, and the
# app's address, for the cards' links. Each tool has its `definition` for tools/list and `call(arguments)`, which
# returns the text Claude reads, or raises MCP::Tools::Error saying what to fix. Block content takes the in-app
# assistant's schema (Assistant::Tools::CONTENT), for the same types (Assistant::Tools::WRITABLE).
class MCP::Tool
  def initialize(user, base_url)
    @user = user
    @base_url = base_url
  end

  # list_organizations, create_card…: its class's name.
  def name
    self.class.name.demodulize.underscore
  end

  private
    def cards
      Topic.saved.visible_to(@user)
    end

    def organization(slug)
      Organization.find_by(slug: slug.to_s) ||
        raise(MCP::Tools::Error, "There's no company \"#{slug}\". The organization_ids are: #{Organization.alphabetically.pluck(:slug).join(", ")}.")
    end

    def card(id)
      cards.find_by(id: id.to_s) ||
        raise(MCP::Tools::Error, "There's no card #{id} that #{@user.name} can see. Someone else's unpublished cards can't be seen or changed.")
    end

    def kind(name)
      return Kind.ordered.first if name.blank?

      Kind.find_by(name: name.to_s) || raise(MCP::Tools::Error, "There's no kind \"#{name}\". The kinds are: #{kind_names.join(", ")}.")
    end

    # The objects in a list Claude sent, like a card's blocks or the changes to it.
    def objects(arguments, key)
      list = arguments[key] || []
      raise MCP::Tools::Error, "\"#{key}\" is a list of objects." unless list.is_a?(Array) && list.all?(Hash)

      list
    end

    def kind_names
      Kind.ordered.pluck(:name)
    end

    def block_schema
      { type: "object", additionalProperties: false, required: %w[ type ],
        properties: { type: { type: "string", enum: Assistant::Tools::WRITABLE }, **Assistant::Tools::CONTENT } }
    end

    # A new block on `topic`, not saved, from what Claude wrote for it.
    def new_block(topic, input)
      type = input["type"].to_s
      unless Assistant::Tools::WRITABLE.include?(type)
        raise MCP::Tools::Error, "\"#{type}\" isn't a type of block you can write. They are: #{Assistant::Tools::WRITABLE.join(", ")}."
      end

      block = topic.blocks.new(type: Block.class_for(type).name)
      block.assistant_content = input
      raise MCP::Tools::Error, "A #{type} block takes its content in \"#{block.shape}\", and it was empty." if block.empty?

      block
    end

    def card_url(topic)
      @base_url + Rails.application.routes.url_helpers.topic_path(topic)
    end

    # A card the way the connector reads it, with its blocks' ids to change them, and whether the user may delete it in
    # the app, for Claude to say why it can't when asked to (decision 86).
    def card_json(topic)
      {
        card_id: topic.id, organization_id: topic.organization.slug, organization: topic.organization.name, title: topic.title,
        kind: topic.kind.name, published: topic.published?, **(topic.creator ? { created_by: topic.creator.name } : {}),
        **(topic.editor ? { edited_by: topic.editor.name } : {}),
        deletable: topic.deletable_by?(@user),
        updated: topic.updated_at.to_date.iso8601, url: card_url(topic),
        blocks: topic.blocks.map { |block| { block_id: block.id, **block.to_assistant } }
      }
    end

    # A card's answer that its view shows (MCP::CardView): the text Claude reads, and in structuredContent, which hosts
    # give the view and keep from Claude, the card, the HTML of its page and of its form as the app draws them and, when
    # the user may publish it, the key that lets the view do it (PublishCard).
    def with_view(text, topic)
      key = topic.signed_id(purpose: :publish) if !topic.published? && topic.creator_id == @user.id
      locals = {
        topic: topic, publish: key.present?, card_url: card_url(topic),
        organization_url: @base_url + Rails.application.routes.url_helpers.organization_path(topic.organization)
      }
      page = ApplicationController.render(partial: "mcp/page", locals: locals)
      form = ApplicationController.render(partial: "mcp/builder", locals: locals)
      { text: text, structuredContent: card_json(topic).merge(page_html: page, html: form, publish_key: key).compact }
    end

    # The user's whole answer once a card is written, word for word (decision 82): the card shows right above it where
    # the chat can show it, and its title is a link to it everywhere else, since the server can't tell which (MAR-87). In
    # the tool's own answer, which Claude follows more closely than the connector's instructions, read once at the start.
    def reply(topic, done)
      line = "Tarjeta [#{topic.title}](#{card_url(topic)})#{" sin publicar" unless topic.published?} #{done}"
      "Your whole answer to the user, word for word:\n\n#{line.end_with?(".") ? line : "#{line}."}\n\n" \
        "¿Querés que cambie algo? También podés cambiarla vos desde el link.\n\n" \
        "Don't add \"Listo\" or anything like it, don't say again that it's unpublished or remind them to press " \
        "\"Publicar\" (the button is on the card, in the chat or on its page in the app), and don't describe what's on the card. " \
        "Before the question, add one short sentence only for what isn't on the card or isn't obvious, like a date you worked out."
    end

    # Where a card stands, after creating or changing it.
    def standing(topic)
      topic.published? ? "It's published: everyone sees it." : "It's unpublished: only #{@user.name} sees it."
    end
end
