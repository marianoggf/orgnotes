require "test_helper"

class MCP::ServerTest < ActiveSupport::TestCase
  setup { @server = MCP::Server.new(user: users(:mariano), base_url: "http://orgnotes.test") }

  def call(name, arguments = {})
    @server.reply_to("jsonrpc" => "2.0", "id" => 1, "method" => "tools/call", "params" => { "name" => name, "arguments" => arguments.deep_stringify_keys })[:result]
  end

  def text(name, arguments = {})
    result = call(name, arguments)
    assert_not result[:isError], result.dig(:content, 0, :text)
    result.dig(:content, 0, :text)
  end

  def json(name, arguments = {})
    JSON.parse(text(name, arguments))
  end

  def error(name, arguments = {})
    result = call(name, arguments)
    assert result[:isError]
    result.dig(:content, 0, :text)
  end

  test "an initialize asking for a version it doesn't know gets the newest, and an unknown method or tool is an error" do
    assert_equal "2025-11-25", @server.reply_to("jsonrpc" => "2.0", "id" => 1, "method" => "initialize", "params" => { "protocolVersion" => "1999-01-01" })[:result][:protocolVersion]
    assert_equal(-32601, @server.reply_to("jsonrpc" => "2.0", "id" => 1, "method" => "prompts/list")[:error][:code])
    assert_equal(-32602, @server.reply_to("jsonrpc" => "2.0", "id" => 1, "method" => "tools/call", "params" => { "name" => "delete_everything" })[:error][:code])
    assert_equal(-32600, @server.reply_to("nope")[:error][:code])
  end

  test "on a developer's machine it says it's the local copy, to be used only when asked for" do
    production = @server.reply_to("jsonrpc" => "2.0", "id" => 1, "method" => "initialize", "params" => {})[:result]
    assert_equal "Affari Ferrari", production.dig(:serverInfo, :title)
    assert_no_match "local", production[:instructions]

    Rails.configuration.x.local_copy = true
    local = @server.reply_to("jsonrpc" => "2.0", "id" => 1, "method" => "initialize", "params" => {})[:result]
    assert_equal [ "affari-ferrari-local", "Affari Ferrari (local)" ], local[:serverInfo].values_at(:name, :title)
    assert_match "only when the user's message says \"local\"", local[:instructions]
  ensure
    Rails.configuration.x.local_copy = nil
  end

  test "list_organizations has every company with the cards the user sees, and the kinds" do
    result = json("list_organizations")

    assert_equal [ { "organization_id" => "aldea", "name" => "Aldea S.A.", "tagline" => "Un campo en Mendoza", "cards" => 3 },
      { "organization_id" => "bosque", "name" => "Bosque SAS", "tagline" => "Alquila un galpón", "cards" => 2 } ], result["organizations"]
    assert_equal [ "General", "Personal de empresa", "Decisiones" ], result["kinds"]
  end

  test "read_organization has its profile and the cards the user sees, their own unpublished ones too, with links and block ids" do
    result = json("read_organization", organization_id: "bosque")

    assert_equal "Bosque SAS", result["name"]
    assert_equal [ "El galpón", "Una idea suelta" ], result["cards"].pluck("title")
    idea = result["cards"].last
    assert_equal [ false, "Mariano Gonzalez", "http://orgnotes.test/topics/#{topics(:idea).id}" ], idea.values_at("published", "created_by", "url")
    assert_equal({ "block_id" => blocks(:idea_text).id, "type" => "text", "text" => "Poner paneles solares en el techo del galpón." }, idea["blocks"].sole)
    assert_match "The organization_ids are: aldea, bosque", error("read_organization", organization_id: "nada")
  end

  test "search_cards finds by words, without minding accents or case, in the cards the user sees" do
    result = json("search_cards", query: "Galpon")

    assert_equal [ "El galpón", "Una idea suelta" ], result["cards"].pluck("title")
    assert_equal [ "aldea" ], json("search_cards", query: "cristina ferrari").dig("cards").pluck("organization_id").uniq
    assert_equal "No card has any of those words.", text("search_cards", query: "alquiler", organization_id: "aldea")
    assert_equal "No card has any of those words.", text("search_cards", query: "tractor")
    assert_match "three letters or more", error("search_cards", query: "a y")
  end

  test "a deleted card isn't there for the connector" do
    topics(:shed).soft_delete

    assert_match "There's no card", error("read_card", card_id: topics(:shed).id)
    assert_equal [ "Una idea suelta" ], json("read_organization", organization_id: "bosque")["cards"].pluck("title")
    assert_equal [ "Una idea suelta" ], json("search_cards", query: "galpon")["cards"].pluck("title")
  end

  test "the connector never deletes: no tool does, and Claude is told what to say, by whether the user may delete the card" do
    topics(:shed).update!(creator: users(:ana))

    assert_empty @server.reply_to("jsonrpc" => "2.0", "id" => 1, "method" => "tools/list")[:result][:tools].pluck(:name).grep(/delete|remove/)
    assert_match "You can't delete cards", @server.reply_to("jsonrpc" => "2.0", "id" => 1, "method" => "initialize", "params" => {})[:result][:instructions]
    assert_equal false, json("read_card", card_id: topics(:shed).id)["deletable"]
    assert_equal true, json("read_card", card_id: topics(:idea).id)["deletable"]
    assert_equal true, json("read_card", card_id: topics(:people).id)["deletable"]
  end

  test "read_card reads a card the user sees, never someone else's unpublished one" do
    assert_equal "Con quién hablar", json("read_card", card_id: topics(:people).id)["title"]
    assert_match "Someone else's unpublished cards can't be seen", error("read_card", card_id: topics(:others_idea).id)
    assert_match "There's no card", error("read_card", card_id: topics(:new_draft).id)
  end

  test "create_card makes an unpublished card of the user's, last, with its first version, and gives its link" do
    answer = text("create_card", organization_id: "aldea", title: " Vacunación ", kind: "Personal de empresa", blocks: [
      { type: "text", text: "Se vacunó todo el rodeo." },
      { type: "todo", todos: [ { text: "Pedir el certificado", done: false } ] },
      { type: "event", rows: [ { first: "15 ene 2027", second: "Próxima vacunación" } ] }
    ])

    topic = Topic.order(:id).last
    assert_equal [ "Vacunación", "Personal de empresa", false, users(:mariano), 1 ], [ topic.title, topic.kind.name, topic.published?, topic.creator, topic.position ]
    assert_equal %w[ text todo event ], topic.blocks.map(&:type_key)
    assert_equal [ [ "Vacunación", users(:mariano) ] ], topic.versions.map { |version| [ version.title, version.user ] }
    assert_equal "Mariano Gonzalez", JSON.parse(answer.lines.last)["edited_by"]
    assert_match "It's unpublished: only Mariano Gonzalez sees it.", answer
    assert_not Topic.visible_to(users(:ana)).include?(topic)
  end

  test "create_card says what to fix, and makes nothing" do
    assert_no_difference "Topic.count" do
      assert_match "needs a title", error("create_card", organization_id: "aldea", title: " ", blocks: [])
      assert_match "no kind \"Chismes\"", error("create_card", organization_id: "aldea", title: "Algo", kind: "Chismes", blocks: [])
      assert_match "isn't a type of block you can write", error("create_card", organization_id: "aldea", title: "Algo", blocks: [ { type: "picture" } ])
      assert_match "takes its content in \"items\"", error("create_card", organization_id: "aldea", title: "Algo", blocks: [ { type: "text", text: "Bien" }, { type: "list", items: [ " " ] } ])
      assert_match "is a list of objects", error("create_card", organization_id: "aldea", title: "Algo", blocks: { type: "text", text: "Bien" })
    end
  end

  test "edit_card changes the title, the kind and the blocks in order, as one version to undo in the app" do
    card = topics(:people)
    people = blocks(:people_list)

    answer = text("edit_card", card_id: card.id, title: "Contactos", kind: "Decisiones", changes: [
      { action: "add", type: "text", text: "A quién llamar.", before: people.id },
      { action: "replace", block_id: people.id, rows: [ { first: "Cristina Ferrari", second: "Presidenta" } ] },
      { action: "add", type: "link", items: [ "https://example.com" ] },
      { action: "move", block_id: people.id }
    ])

    card.reload
    assert_equal [ "Contactos", "Decisiones" ], [ card.title, card.kind.name ]
    assert_equal %w[ text link people ], card.blocks.map(&:type_key)
    assert_equal [ [ "Cristina Ferrari", "Presidenta" ] ], card.blocks.last.content
    assert_equal [ [ "Con quién hablar", nil ], [ "Contactos", users(:mariano) ] ], card.versions.map { |version| [ version.title, version.user ] },
      "the card as it was is nobody's, the change the user's"
    assert_match "Changed \"Contactos\", as a new version in its history. It's published: everyone sees it.", answer

    draft = card.edit_draft
    draft.undo
    assert_equal [ "Con quién hablar", %w[ people ] ], [ card.reload.title, card.blocks.map(&:type_key) ]
  end

  test "edit_card moves a block before another, and removes one" do
    card = topics(:papers)
    picture, todo = blocks(:papers_picture), blocks(:papers_todo)

    text("edit_card", card_id: card.id, changes: [ { action: "move", block_id: picture.id, before: todo.id } ])
    assert_equal %w[ picture todo ], card.blocks.reload.map(&:type_key)

    text("edit_card", card_id: card.id, changes: [ { action: "remove", block_id: picture.id } ])
    assert_equal %w[ todo ], card.blocks.reload.map(&:type_key)
  end

  test "edit_card changes all or nothing, and says which change to fix" do
    card = topics(:people)

    answer = error("edit_card", card_id: card.id, title: "Otro", changes: [
      { action: "add", type: "text", text: "Algo" }, { action: "replace", block_id: 0, text: "x" }
    ])

    assert_match "Change 2 (replace): The card has no block 0. Its blocks: #{blocks(:people_list).id} (people)", answer
    assert_equal [ "Con quién hablar", 1 ], [ card.reload.title, card.blocks.count ]
    assert_empty card.versions
    assert_match "can't be rewritten", error("edit_card", card_id: topics(:papers).id, changes: [ { action: "replace", block_id: blocks(:papers_picture).id, text: "x" } ])
    assert_match "Nothing to change", error("edit_card", card_id: card.id)
    assert_match "title can't be empty", error("edit_card", card_id: card.id, title: "")
  end

  test "edit_card changes the user's own unpublished card, which stays unpublished, and refuses someone else's" do
    answer = text("edit_card", card_id: topics(:idea).id, title: "Paneles solares")
    assert_match "It's unpublished: only Mariano Gonzalez sees it", answer
    assert_equal "Paneles solares", topics(:idea).reload.title

    assert_match "Someone else's unpublished cards can't be seen or changed", error("edit_card", card_id: topics(:others_idea).id, title: "Mía")
    assert_equal "La idea de Ana", topics(:others_idea).reload.title
  end

  test "request_file_upload gives a link for each file, and attach_files puts the ones that arrived on the card, as one version" do
    card = topics(:people)

    answer = text("request_file_upload", card_id: card.id, names: [ " Acta de asamblea.pdf ", "galpón.jpg", "nota.docx" ])
    uploads = JSON.parse(answer.lines.last)["uploads"]
    assert_equal [ "Acta de asamblea.pdf", "galpón.jpg", "nota.docx" ], uploads.pluck("name")
    assert_match %r{\Ahttp://orgnotes.test/mcp/uploads/[\w=-]+\z}, uploads.first["link"]
    assert_match "curl -sS -T", answer
    assert_match "they add orgnotes.test in Claude's settings", answer
    assert_equal %w[ people ], card.blocks.reload.map(&:type_key), "nothing is on the card yet"

    waiting = error("attach_files", card_id: card.id, upload_ids: uploads.pluck("upload_id"))
    assert_match "No file has arrived for upload #{uploads.first["upload_id"]} (\"Acta de asamblea.pdf\")", waiting
    assert_match "Nothing was added", waiting

    uploads.zip(%w[ acta.pdf photo.jpg nota.docx ]) { |upload, file| MCP::Upload.receive(upload["link"].split("/").last, file_fixture(file).open) }
    shown = call("attach_files", card_id: card.id, upload_ids: uploads.pluck("upload_id"))

    assert_equal %w[ people document picture ], card.blocks.reload.map(&:type_key), "in their order, the documents together where the first one comes"
    assert_equal [ "Acta de asamblea.pdf", "nota.docx" ], card.blocks.second.files_with_labels.map(&:last)
    assert_equal [ "application/pdf", "image/jpeg" ], [ card.blocks.second.files.first.content_type, card.blocks.last.files.sole.content_type ]
    assert_equal [ nil, users(:mariano) ], card.versions.map(&:user), "the card as it was, and the files as one change of the user's"
    assert_match "Added \"Acta de asamblea.pdf\", \"galpón.jpg\", \"nota.docx\" to \"Con quién hablar\"", shown.dig(:content, 0, :text)
    assert_match "Acta de asamblea.pdf", shown.dig(:structuredContent, :html)

    assert_match "There's no upload #{uploads.first["upload_id"]} waiting for this card", error("attach_files", card_id: card.id, upload_ids: uploads.pluck("upload_id"))
    card.edit_draft.undo
    assert_equal %w[ people ], card.blocks.reload.map(&:type_key)
  end

  test "an upload goes only on the card it was asked for, by the user who asked, and to a card they see" do
    upload = JSON.parse(text("request_file_upload", card_id: topics(:people).id, names: [ "acta.pdf" ]).lines.last)["uploads"].sole
    MCP::Upload.receive(upload["link"].split("/").last, file_fixture("acta.pdf").open)

    assert_match "There's no upload #{upload["upload_id"]} waiting for this card", error("attach_files", card_id: topics(:shed).id, upload_ids: [ upload["upload_id"] ])
    ana = MCP::Server.new(user: users(:ana), base_url: "http://orgnotes.test")
    theirs = ana.reply_to("jsonrpc" => "2.0", "id" => 1, "method" => "tools/call",
      "params" => { "name" => "attach_files", "arguments" => { "card_id" => topics(:people).id, "upload_ids" => [ upload["upload_id"] ] } })[:result]
    assert theirs[:isError]
    assert_equal %w[ people ], topics(:people).blocks.map(&:type_key)

    assert_match "Someone else's unpublished cards can't be seen", error("request_file_upload", card_id: topics(:others_idea).id, names: [ "acta.pdf" ])
    assert_match "Give each file's name", error("request_file_upload", card_id: topics(:people).id, names: [ " " ])
    assert_match "Give each file's name", error("request_file_upload", card_id: topics(:people).id, names: Array.new(11, "a.pdf"))
    assert_match "Give the upload_ids", error("attach_files", card_id: topics(:people).id, upload_ids: [])
  end

  test "the card's view is a resource, said at initialize, and create_card and edit_card show it, publish_card only to it" do
    start = @server.reply_to("jsonrpc" => "2.0", "id" => 1, "method" => "initialize", "params" => {})[:result]
    assert_equal({ "io.modelcontextprotocol/ui" => {} }, start.dig(:capabilities, :extensions))
    assert_equal [ "ui://affari-ferrari/card" ], @server.reply_to("jsonrpc" => "2.0", "id" => 2, "method" => "resources/list")[:result][:resources].pluck(:uri)

    contents = @server.reply_to("jsonrpc" => "2.0", "id" => 3, "method" => "resources/read", "params" => { "uri" => "ui://affari-ferrari/card" })[:result][:contents].sole
    assert_equal "text/html;profile=mcp-app", contents[:mimeType]
    assert_match "<html lang=\"es\">", contents[:text]
    assert_match "Abrir en la app", contents[:text]
    assert_match %(<footer class="site-foot" id="foot" hidden>\n  ¿Una idea o algo que anda mal?\n  <a class="site-foot-link" href="">Contanos</a>), contents[:text]
    assert_match "#feedback-modal", contents[:text]
    assert_equal(-32002, @server.reply_to("jsonrpc" => "2.0", "id" => 4, "method" => "resources/read", "params" => { "uri" => "ui://otra" })[:error][:code])

    tools = @server.reply_to("jsonrpc" => "2.0", "id" => 5, "method" => "tools/list")[:result][:tools].index_by { |tool| tool[:name] }
    assert_equal %w[ model app ], tools["create_card"].dig(:_meta, :ui, :visibility)
    assert_equal "ui://affari-ferrari/card", tools["edit_card"].dig(:_meta, :ui, :resourceUri)
    assert_equal %w[ app ], tools["publish_card"].dig(:_meta, :ui, :visibility)
    assert_equal %w[ model app ], tools["show_cards"].dig(:_meta, :ui, :visibility)
    assert_equal %w[ app ], tools["open_card"].dig(:_meta, :ui, :visibility)
    assert_nil tools["read_card"][:_meta]
    assert_nil tools["request_file_upload"][:_meta]
    assert_equal "ui://affari-ferrari/card", tools["attach_files"].dig(:_meta, :ui, :resourceUri)
  end

  test "show_cards lists the cards Claude picked as the app does, each with why, and asks with their links, writing nothing yet" do
    shown = call("show_cards", cards: [ { card_id: topics(:shed).id, reason: "Ya tiene los datos del galpón" }, { card_id: topics(:idea).id, reason: "" } ])
    list = shown.dig(:structuredContent, :list_html)

    assert_equal [ "El galpón", "Una idea suelta" ], shown.dig(:structuredContent, :cards).pluck(:title)
    assert_equal "http://orgnotes.test/organizations/#{organizations(:bosque).to_param}", shown.dig(:structuredContent, :url)
    assert_match %(<li class="entry">), list
    assert_match "Ya tiene los datos del galpón", list
    assert_match %(href="/topics/#{topics(:idea).id}"), list
    assert_match "Borrador", list
    assert_match "+ Agregar tarjeta", list
    assert_match %(href="http://orgnotes.test/organizations/#{organizations(:bosque).to_param}">← Bosque SAS), list
    text = shown.dig(:content, 0, :text)
    assert_match "word for word:\n\n¿Lo sumo a [El galpón](http://orgnotes.test/topics/#{topics(:shed).id}) o a " \
      "[Una idea suelta](http://orgnotes.test/topics/#{topics(:idea).id}), o hago una tarjeta nueva? También podés abrir una " \
      "desde su link y cambiarla vos.", text
    assert_no_match "ahí arriba", text
    assert_match "If they haven't said yet what they want to add, end it with: \"Y contame qué querés agregar.\"", text
    assert_match "Write nothing until they answer.", text

    from_two = call("show_cards", cards: [ { card_id: topics(:shed).id, reason: "Galpón" }, { card_id: topics(:about).id, reason: "Campo" } ])
    assert_no_match "← ", from_two.dig(:structuredContent, :list_html)
    assert_equal "http://orgnotes.test/", from_two.dig(:structuredContent, :url)
    one = call("show_cards", cards: [ { card_id: topics(:shed).id, reason: "Galpón" } ]).dig(:content, 0, :text)
    assert_match "¿Lo sumo a [El galpón](http://orgnotes.test/topics/#{topics(:shed).id}) o hago una tarjeta nueva? " \
      "También podés abrirla desde su link y cambiarla vos.", one
    three = call("show_cards", cards: [ { card_id: topics(:shed).id, reason: "a" }, { card_id: topics(:idea).id, reason: "b" },
      { card_id: topics(:about).id, reason: "c" } ]).dig(:content, 0, :text)
    assert_match "¿Lo sumo a [El galpón](http://orgnotes.test/topics/#{topics(:shed).id}), a [Una idea suelta](http://orgnotes.test/topics/" \
      "#{topics(:idea).id}) o a [#{topics(:about).title}](http://orgnotes.test/topics/#{topics(:about).id}), o hago", three
    assert_match "Someone else's unpublished cards", error("show_cards", cards: [ { card_id: topics(:others_idea).id, reason: "Suya" } ])
    assert_match "at least one card", error("show_cards", cards: [])
  end

  test "open_card gives the view a card's page and form, as create_card does, and never someone else's unpublished one" do
    opened = call("open_card", card_id: topics(:idea).id)
    assert_equal topics(:idea), Topic.find_signed(opened.dig(:structuredContent, :publish_key), purpose: :publish)
    assert_match %(class="add-card publish"), opened.dig(:structuredContent, :page_html)
    assert_match %(class="add-card publish"), opened.dig(:structuredContent, :html)
    assert_match "opened \"Una idea suelta\" from the list", opened.dig(:content, 0, :text)

    assert_match "Someone else's unpublished cards", error("open_card", card_id: topics(:others_idea).id)
  end

  test "create_card and edit_card give the view the card, and the key to publish it only while it's the user's to publish" do
    created = call("create_card", organization_id: "aldea", title: "Seguro", blocks: [ { type: "text", text: "Vence en marzo." } ])
    view = created[:structuredContent]
    assert_equal "Seguro", view[:title]
    assert_equal Topic.last, Topic.find_signed(view[:publish_key], purpose: :publish)
    assert_no_match view[:publish_key], created.dig(:content, 0, :text)
    assert_match %(value="Seguro"), view[:html]
    assert_match %(data-block-id="#{Topic.last.blocks.sole.id}"), view[:html]
    assert_match "Vence en marzo.</textarea>", view[:html]
    assert_match "Borrador", view[:html]
    assert_match %(class="add-card publish" type="button" aria-describedby="publish_tip"), view[:html]
    assert_match %(id="publish_tip" role="tooltip"), view[:html]
    assert_no_match "publish-help", view[:html]
    assert_no_match "card-save", view[:html], "it saves itself, as the app's form does"
    assert_match %(href="http://orgnotes.test/topics/#{Topic.last.id}"), view[:html]
    assert_match "word for word:\n\nTarjeta [Seguro](http://orgnotes.test/topics/#{Topic.last.id}) sin publicar creada en Aldea S.A.\n\n¿Querés que cambie algo? También podés cambiarla vos desde el link.", created.dig(:content, 0, :text)

    assert_match %(data-to-page), view[:html], "the form's three dots go back to the page"

    edited = call("edit_card", card_id: topics(:shed).id, title: "El galpón grande")
    assert_nil edited.dig(:structuredContent, :publish_key)
    assert_match "Tarjeta [El galpón grande](http://orgnotes.test/topics/#{topics(:shed).id}) actualizada.", edited.dig(:content, 0, :text)
    assert_no_match %(class="add-card publish"), edited.dig(:structuredContent, :html)
    assert_no_match %(class="add-card publish"), edited.dig(:structuredContent, :page_html)
  end

  test "the view shows the card first as its page in the app, every text whole, with Editar to its form and files by name" do
    long = "Cris se opone a una exclusividad de 90 días hábiles con renovación automática, y pide que lo charlen antes con la inmobiliaria."
    created = call("create_card", organization_id: "aldea", title: "La venta", blocks: [
      { type: "event", rows: [ { first: "13 nov 2026", second: long } ] }, { type: "text", text: "Vence en marzo." }
    ])
    page = created.dig(:structuredContent, :page_html)

    assert_match %(<div class="show">), page
    assert_match %(<ul class="timeline"><li><span class="when">13 nov 2026</span><span>#{long}</span></li></ul>), page
    assert_match %(<p class="notes">Vence en marzo.</p>), page
    assert_match "<h2>La venta</h2>", page
    assert_match "Actualizada hoy · <span class=\"unpublished\">Borrador</span>", page
    assert_match %(<button class="add-card publish" type="button">Publicar</button>), page
    assert_match %(<button class="me-item show-edit" type="button" role="menuitem" data-to-form), page
    assert_match %(class="card-edit"), page, "the round pencil in its corner, as on its page"
    assert_match %(href="http://orgnotes.test/topics/#{Topic.last.id}"><svg), page
    assert_match %(href="http://orgnotes.test/organizations/#{organizations(:aldea).to_param}">← Aldea S.A.), page
    assert_no_match "<input", page.remove(%(<input type="hidden" name="original_id")), "nothing to type in until Editar"

    papers = call("open_card", card_id: topics(:papers).id).dig(:structuredContent, :page_html)
    assert_match "El acta firmada", papers
    assert_no_match "/rails/active_storage", papers, "the files live behind the app's sign-in, so their names stand in"
  end

  test "publish_card publishes the user's own card with the key the view got, and nothing without it" do
    key = topics(:idea).signed_id(purpose: :publish)

    assert_match "only the card's view can publish it", error("publish_card", publish_key: "inventada").downcase
    assert_match "only the card's view can publish it", error("publish_card", publish_key: topics(:idea).signed_id).downcase
    assert_match "only the card's view can publish it", error("publish_card", publish_key: topics(:others_idea).signed_id(purpose: :publish)).downcase
    ana = MCP::Server.new(user: users(:ana), base_url: "http://orgnotes.test")
    assert ana.reply_to("jsonrpc" => "2.0", "id" => 1, "method" => "tools/call",
      "params" => { "name" => "publish_card", "arguments" => { "publish_key" => key } })[:result][:isError]
    assert_not topics(:idea).reload.published?
    assert_not topics(:others_idea).reload.published?

    published = call("publish_card", publish_key: key)
    assert topics(:idea).reload.published?
    assert_match "everyone sees it now", published.dig(:content, 0, :text)
    assert published.dig(:structuredContent, :published)
    assert_nil published.dig(:structuredContent, :publish_key)
    assert_no_match "Borrador", published.dig(:structuredContent, :html)
    assert_no_match "Borrador", published.dig(:structuredContent, :page_html)
    assert_match "Publicada. Ahora la ven todos.", published.dig(:structuredContent, :page_html), "the app's toast, for the view to show"
  end
end
