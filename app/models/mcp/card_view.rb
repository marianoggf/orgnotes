# The card as Claude shows it in the chat, an MCP App (decision 78): when create_card or edit_card answers, a host that
# can (claude.ai, Claude's desktop app) asks for this page and shows the card there as its form in the app, where the
# user changes it and presses "Publicar". Hosts that can't show it get the tools' text, as before.
# When show_cards answers, it shows the related cards as the company's list in the app, and a row opens that card's
# form there (open_card).
# A page in the host's sandbox: everything inline, and it talks to the host only through postMessage.
class MCP::CardView
  URI = "ui://affari-ferrari/card".freeze
  MIME_TYPE = "text/html;profile=mcp-app".freeze
  EXTENSION = "io.modelcontextprotocol/ui".freeze

  # Its entry in resources/list.
  def self.resource
    { uri: URI, name: "card", title: I18n.t("mcp.card_view.title"), mimeType: MIME_TYPE }
  end

  # Its contents in resources/read.
  def self.contents
    [ { uri: URI, mimeType: MIME_TYPE, text: html, _meta: { ui: { prefersBorder: true } } } ]
  end

  def self.html
    ApplicationController.render(template: "mcp/card_view", layout: false)
  end

  # The app's own stylesheet, inline: the sandbox loads nothing from outside, and the card looks as on its page.
  def self.stylesheet
    Rails.application.assets.load_path.find("application.css").content.dup.force_encoding(Encoding::UTF_8)
  end

  # What a tool's definition says to be shown with it, and who may call it: the model, the page, or both.
  def self.tool_meta(visibility = %w[ model app ])
    { ui: { resourceUri: URI, visibility: visibility } }
  end
end
