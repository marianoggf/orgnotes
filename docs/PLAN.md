# Build plan

The app replaces the HTML prototype at `~/Projects/personal/orgnotes-data/prototype/index.html` (Spanish UI, vanilla
JS). Its screens, wording, colours and behaviour are the reference. `docs/DECISIONS.md` has the reasons behind each
choice; sections 17 to 19 cover the AI and this Rails app.

Naming: the prototype's company → entry → part are `Organization` → `Topic` → `Block` here. On screen they keep the
prototype's Spanish words ("empresa", "tarjeta"), from `es.yml`.

## Structure

```
app/
  models/
    organization.rb              # has_many :topics; cover and logo (Active Storage)
    topic.rb                     # belongs_to :organization; has_many :blocks; plain_text; draft or saved
    block.rb                     # STI base: topic, position, content (jsonb)
    block/
      text.rb  list.rb  todo.rb  people.rb  event.rb  link.rb
      number.rb  place.rb  picture.rb  video.rb  document.rb
    concerns/
      positionable.rb            # drag ordering, used by Topic and Block
    user.rb  session.rb  current.rb
    assistant/
      conversation.rb            # table: belongs to an organization or a topic
      message.rb                 # table: one record per message
      prompt.rb                  # plain class: instructions + the organization's context
      tools/
        read_organization.rb  request_file.rb                         # read
        set_title.rb  add_block.rb  replace_block.rb  remove_block.rb # only on a draft
  controllers/
    organizations_controller.rb
    topics_controller.rb         # update also saves a draft and reorders
    blocks_controller.rb
    sessions_controller.rb       # Google OAuth callback and sign-out
    assistant/
      messages_controller.rb     # create: adds the message and queues the reply
  jobs/
    assistant/reply_job.rb       # runs the loop with Claude, streams over Turbo Streams
    backup_job.rb                # nightly pg_dump plus the storage folder, keeps 30
  views/
    organizations/  topics/  assistant/  sessions/
    blocks/                      # one partial per block type
  javascript/controllers/        # sortable, chat, microphone
config/locales/es.yml
config/recurring.yml             # schedules the backup
lib/tasks/import.rake            # loads the real organizations from a folder
db/seeds.rb
```

## Decisions to build on

- **Blocks:** STI, one subclass per type, content in a `jsonb` column. Each subclass validates its content's shape
  and has `plain_text`. The date type is `Block::Event` (`Block::Date` would shadow Ruby's `Date`).
  Content shapes come from the prototype: text is a string; list and link are strings; todo is `[done, text]`;
  people, event, number and place are rows of two strings; picture is a file plus an optional caption; document is a
  file plus a name; video is a file.
- **Ordering:** a `Positionable` concern (no gem), used by topics within an organization and blocks within a topic.
  Reordering is an `update` with the new position; dragging reuses the prototype's approach in a Stimulus
  controller, no library.
- **Drafts:** a new topic is a draft in the database. The assistant edits drafts only. "Guardar tarjeta" is
  `topics#update` and clears the draft flag. Editing a saved topic works on a draft copy that replaces the original
  when saved. Drafts never show in the organization's list.
- **Sign-in:** Google only, no passwords. `omniauth-google-oauth2` + `omniauth-rails_csrf_protection`. A user record
  plus a database-backed `Session` and `Current`, like the Rails 8 authentication generator, without its password
  parts. Only emails on an allow list may sign in; for now `marianoggf@gmail.com` (keep the list in credentials or
  config, not hard-coded in the controller). Every page requires sign-in. Every user has the same permissions.
  The button looks like "Log in with Google" on a dark rounded button with the Google "G" (in Spanish:
  "Entrar con Google"). The client ID and secret go in credentials; until they exist, the sign-in page should say
  sign-in isn't configured, and development may offer a dev-only sign-in for the allowed email so the app can be
  used locally.
- **Assistant:** the `anthropic` gem, model `claude-opus-5-5`, called from a job on the server, never from the
  browser. The key is in credentials (`anthropic.api_key`). One class per tool. Web search is Anthropic's
  server-side tool (`web_search_20260209`), with no class. The system prompt carries the organization's profile and
  every saved topic; it is cached. On a topic form the assistant fills in the draft through its tools and never
  saves; on an organization page it only answers questions. Conversations and messages are stored. The prototype's
  `aiSystem()`, `aiAskSystem()` and `AI_TOOLS` are the reference for the prompts and the tools. The widget is the
  prototype's Intercom-like launcher and panel. Check the gem's real API (its README, `BaseTool`, the tool runner)
  before writing the loop; don't guess method names.
- **Real data:** `lib/tasks/import.rake` loads organizations from a folder given as an argument
  (`bin/rails "import:organizations[/path/to/seed]"`). The format is the prototype's seed:
  `<folder>/empresas/<slug>/<slug>.md`, with a json block under "## Empresa" (the company) and one json block per
  entry under "## Entradas", in order; file paths are relative to the md (`archivos/…`). See
  `~/Projects/personal/orgnotes-data/seed/herramientas/md-a-html.py` for the exact parsing. Files are attached through
  Active Storage. The task is idempotent (running it twice duplicates nothing), keeps each entry's date and order,
  counts what it loaded, and fails loudly on a missing file. The import logic lives in a model-side class the task
  calls.
- **Seeds:** for now `db/seeds.rb` runs the same importer on `ENV.fetch("ORGNOTES_SEED_DIR",
  "~/Projects/personal/orgnotes-data/seed")` and does nothing (with a one-line note) when the folder isn't there, so CI
  passes.
- **Backups:** `BackupJob`, nightly through `config/recurring.yml`: a `pg_dump` and a copy of the storage folder,
  keeping the last 30, and a copy of each encrypted in Cloudflare R2 (decision 90).
- **Search:** `Organization::Search` and `SearchesController` (decision 30).
- **MCP connector:** built (decision 54): an OAuth 2.1 server by hand, a stateless MCP endpoint at `/mcp`, six tools.
- **Deployment:** done (decision 73): Kamal to an Oracle Cloud VM, at https://affariferrari.family. Every merge to
  main deploys itself once CI passes (decision 74).

## Order of work

1. Data model, migrations, the importer, seeds, model tests.
2. Google sign-in.
3. Screens: the organizations list, an organization page, a topic page, the topic form (the card builder), with the
   prototype's look. Then settings.
4. The assistant: on the topic form, then on the organization page.
5. Backups.

Commit after each step with `bin/ci` green.
