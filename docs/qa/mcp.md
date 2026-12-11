# The MCP connector: connecting Claude, and its unpublished cards

Claude connects to orgnotes as an MCP connector, signs in with the app's own sign-in, and creates and edits cards that
start unpublished (decision 54). The tests cover each endpoint and tool; this is what they can't see: the browser's
pages and a real client going through the whole flow.

Before: `bin/dev` running from the checkout (on a free port: `bin/dev -p 3003 -P tmp/pids/mcp.pid` when another
checkout's server is up, since they share `tmp/pids/server.pid`). The development database holds the real companies:
make a made-up one to try it on, `bin/rails runner 'Organization.create!(name: "Estancia de Prueba MCP")'`, and
destroy it after.

1. Register a client and open its consent page:
   `curl -s -X POST localhost:3003/oauth/clients -H 'Content-Type: application/json' -d '{"redirect_uris":["http://localhost:54999/callback"],"token_endpoint_auth_method":"none"}'`,
   then open `localhost:3003/oauth/authorization/new?client_id=<client_id>&redirect_uri=http%3A%2F%2Flocalhost%3A54999%2Fcallback&response_type=code&code_challenge=E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM&code_challenge_method=S256&state=prueba`.
   → Signed out, it goes to "Ingresar" first and comes back to it after signing in.
   → One quiet centred card: Claude's sparkle in the AI's gradient, "···", the app's lock; "Conectar Claude con
   Affari Ferrari" on one line; "Entraste como <your email>"; three lines with a tick (see the companies and cards,
   create unpublished cards, edit with each change in the history); Cancelar and Permitir, inline, on the right.
2. Press Cancelar.
   → The browser goes to `localhost:54999/callback?error=access_denied&state=prueba` (nothing listens there, so
   Chrome says it can't connect: that's fine).
3. Connect a real Claude Code: `claude mcp add --transport http --scope local orgnotes http://localhost:3003/mcp`,
   then `/mcp`, orgnotes, Authenticate, and in the browser sign in with "Entrar como … (desarrollo)" (Google only
   accepts port 3000's callback) and press Permitir. Ask it to create a card in the made-up company and then to add
   a date to it.
   → Its orgnotes tools appear; the card comes back with `"published": false` and its link, and the edit with the
   date block added.
   Then, with Opus (what production runs), a few asks in a row:
   - "Anotá que hay que renovar el seguro", with no company.
     → It searches first, then asks in one short message which company, which insurance and the due date.
   - "Anotá en <made-up company>: el veterinario es el Dr. Pérez, viene los martes, su cel es …".
     → It creates the card, gives its link, says only you see it until "Publicar", and ends with one to three
     follow-up questions.
   - In a new chat, something more about the same subject ("…el veterinario cobra 80 mil la visita").
     → It finds the card and adds to it instead of making a second one.
   - Back in the first chat, a change and "Listo, así está bien".
     → It edits the card, mentions the block it didn't add, and offers suggestions, recommending a strong model.
   - "Dale, sugerime mejoras".
     → A numbered list, friendly and short, and "No cambio nada hasta que me digas cuáles querés".
4. Open the made-up company.
   → The card is first in the list, the others moved down one, with its kind's pill and a blue "Borrador" after it,
   its tile dashed with a pencil on its corner.
5. Open the card.
   → It opens on its form (decision 128). In the top row: "Guardada <time> · Borrador", undo and redo, "Publicar" in
   the page's soft blue, the history clock (creating it and editing it left two versions), and the three dots (⋮),
   whose menu has "Ver historial", "Hacer un video" and "Eliminar tarjeta" in red, before your avatar.
6. Ask Claude to delete the card.
   → It answers that it can't delete cards and that you can, from the ⋮ at the top of the card, with its link.
7. Press Publicar.
   → The form comes back without "Publicar" and without "Borrador", and "Publicada. Ahora la ven todos." rises at
   its foot; ⋮ now has "Compartir por WhatsApp" too. The card is everyone's now.

7. The plugin, in Claude Desktop: Plugins → Add → Add marketplace → Add from a repository →
   `marianoggf/affari-ferrari` → Sync ("This marketplace is already added" when it's there). Under "From your
   marketplaces", affari-ferrari's + adds it; open it and press Connect on its connector, then Continue, Add.
   → "Affari ferrari is added and ready to use"; Connect detects the sign-in and the client registration on its
   own. Chrome opens claude.ai's "Finish connecting a connector?": you press Continue connecting, sign in and
   Permitir. Back in Desktop, "/affari-ferrari ¿Qué empresas hay?" lists the companies from affari-ferrari.
   To try it from scratch, remove it first from its ⋮ → Remove, ticking its connector too.
   In claude.ai, on that account, a new chat:
   "/affari-ferrari Anotá en <company> una tarjeta "PRUEBA (borrar)" con un texto". This is production: delete the
   card from its ⋮ in the app afterwards.
   → It searches first, then the card shows in the chat as its page in the app: "← <company>", Publicar and the
   three dots; under its title "Actualizada hoy · Borrador", and each line of a long timeline whole, wrapping. Under
   it, the link to the card on affariferrari.family and that only you see it.
   Open the three dots.
   → "Editar" and "Abrir en la app". Editar turns the card into its form: "Guardada <time> · Borrador", Publicar, the
   kind's pill, the title and each part's fields.
   Ask it to add a date to the card.
   → The card shows again, as its page, with the date as its own line.
   Press Editar, change the title in the form and wait about 10 seconds.
   → "Guardada <time>" moves to the current minute. Asked what the card is called now, Claude reads the form ("Check
   the app on screen") and says the new title.
   Open the three dots in the form and press "Guardar y ver completo".
   → Back to the page, with the new title.
   In the form: change its kind from the pill, change a list item, and add a text from the + under the parts.
   → Each change saves on its own ("Guardada <time>") and leaves a version in the card's history.
   Press Publicar in the form, then ask Claude whether the card is published and what it has.
   → "Publicar" and "Borrador" go away; Claude says it's published and lists the new kind, the item and the text.
   On another unpublished card's page, press Publicar.
   → The page comes back without "Publicar" and "Borrador", and a green "Publicada. Ahora la ven todos." rises at
   its foot.
   TODO: try this step again once MAR-125 is deployed (decision 127) — would replace the page, its three dots, Editar
   and "Guardar y ver completo" with: the card shows right away as its form, with only "Publicar" above it and no
   "Contanos" footer under it; a long timeline line wraps in its field; an edit still saves by itself (seen by asking
   Claude the new title); and Publicar leaves "Publicada, ya la ven todos" for a moment, then nothing above the card.
8. Still in claude.ai, "/affari-ferrari-local ¿Qué empresas hay?", with Claude Desktop open on this Mac and nothing
   on the port its config gives the local connector. The port is the one in `mcp-remote`'s URL in
   `~/Library/Application Support/Claude/claude_desktop_config.json` (3007 here), fixed when Desktop starts it: plain
   `bin/dev` (port 3000) isn't seen, and neither Claude nor the skill can pick another port in the chat.
   → The call fails ("fetch failed") and Claude says the local connector doesn't answer; it doesn't use production.
   Ask again in the same chat, with the app still off.
   → It fails again, now as "servidor no disponible": the first failure stopped the connector.
   Start the app on that port (`bin/dev -p 3007 -P tmp/pids/mcp-3007.pid`) and ask again in the same chat, then ask it
   to create a card in the made-up company and add a date.
   → It answers with no restart in Claude Desktop: Desktop starts the connector again at each ask. The tools run
   "Linked to <this Mac>", the companies are the local ones, and the card's link goes to localhost:3007. No form shows
   in the chat: only text.
   In the same chat, a question about "Affari Ferrari" without "local".
   → It uses affari-ferrari, production.
   TODO: try in Claude Desktop itself, with the made-up cards about honey, "/affari-ferrari-local quiero agregar algo
   sobre la miel en <made-up company>" — would add whether Desktop asks with its own picker, as claude.ai does in
   step 9, or in one line with the cards as links.
9. claude.ai against the app on this Mac, without Claude Desktop, through a tunnel. The tunnel is public, so the app
   runs on a database of its own with only made-up data, never the real one. Once:
   `export DATABASE_URL=postgres:///orgnotes_tunnel ORGNOTES_SEED_DIR=/nonexistent`,
   `bin/rails db:create db:schema:load db:seed`, and the made-up company with two cards about honey. The tunnel is
   the personal ngrok account (marianoggf@gmail.com, free), apart from Smile's: its own agent in
   `~/.local/share/ngrok-personal/ngrok` (the free plan wants 3.30 or newer; Smile's stays as it is) and its own config in
   `~/Library/Application Support/ngrok-personal/ngrok.yml`, with the account's fixed address. In claude.ai the
   connector "Affari Ferrari local (túnel)" stays added, at `https://refuse-observant-spilt.ngrok-free.dev/mcp`.
   Each time: `DATABASE_URL=postgres:///orgnotes_tunnel RAILS_DEVELOPMENT_HOSTS=.ngrok-free.dev bin/rails server -p 3009 -P tmp/pids/tunnel-3009.pid`
   and `~/.local/share/ngrok-personal/ngrok http 3009 --config "$HOME/Library/Application Support/ngrok-personal/ngrok.yml" --url https://refuse-observant-spilt.ngrok-free.dev`.
   When claude.ai asks to sign in again, ngrok first shows "You are about to visit…": press Visit Site, then
   "Entrar como … (desarrollo)" and Permitir. Then "En Affari Ferrari local (túnel), quiero agregar algo sobre la
   miel en <company>".
   → No list and no card in the chat: Claude asks with its own picker ("Asking a question"), "¿En qué tarjeta de
   <company> va lo de la miel?", with up to three cards, each its title and why it's related under it, then
   "+ Crear tarjeta nueva" and claude.ai's "Something else". Nothing is written yet.
   Pick "+ Crear tarjeta nueva".
   → Claude asks what to write. Answer "Este año sacamos 300 kilos de miel. Y una fecha: el 13 de noviembre de 2026
   vino el apicultor a revisar las colmenas del monte de atrás y dijo que dos están débiles y hay que alimentarlas
   con jarabe antes del invierno. Hacela igual aunque ya esté."
   → The whole box is the card, white, with no grey around it: on its kind's line, on the right, "Abrir en la app",
   "Descartar" and "Publicar", and nothing under it: no "← company", no saved line, no three dots, no "Contanos". The
   date's long line wraps whole in its field. The answer ends "¿Querés que cambie algo? También podés cambiarla vos
   desde el link.", never "ahí arriba".
   Press Abrir en la app.
   → A new tab opens on the card's address (ngrok's "You are about to visit…" first). Close it.
   Press Publicar.
   → "Publicada, ya la ven todos" takes its place for a few seconds, then it goes, and "Descartar" reads "Eliminar".
   Press Eliminar.
   → The app's modal, "Eliminar tarjeta": "“<title>” se elimina con todas sus versiones. ¿Estás seguro?", Cancelar
   and a red Eliminar. Press Eliminar.
   → Only "Eliminada" is left in the box. Asked what the card says now, Claude answers that it doesn't exist anymore,
   since you pressed Eliminar and confirmed.
   The same two asks from a client that shows only text: `claude -p "…" --mcp-config <file>` with the server at
   `http://localhost:3009/mcp` and a token from `OAuth::Token.issue` in its `Authorization` header.
   → No picker: one line, "¿Dónde lo sumo: a [<card>](…), a [<card>](…) o a [<card>](…)? ¿O armo una tarjeta
   nueva?", each title a link, and nothing written.
   After: stop ngrok and the server. The connector stays; it just doesn't answer while the tunnel is down.
10. Files (decision 123), from a Claude Code with only the local connector: `claude -p "En Affari Ferrari local, en
   <made-up company>: poné en la tarjeta <card> el PDF <path> y la foto <path>. No los leas, solo adjuntalos."
   --mcp-config <file> --allowedTools "mcp__affari-ferrari-local__*" "Bash(curl:*)"`, with the server at
   `http://localhost:<port>/mcp` and a token from `OAuth::Token.issue` in its `Authorization` header.
   → It calls `request_file_upload`, sends each file with `curl -sS -T` (each answers "Uploaded "<name>" (<size>)…"),
   calls `attach_files`, and answers "Tarjeta [<card>](…) actualizada".
   Open the card in the app.
   → The PDF is a document row with the name asked for, and the picture its own part, in the order asked.
   TODO: try in claude.ai on production, once this is deployed, with `affariferrari.family` under Settings →
   Capabilities → "Allowed websites": attach a PDF to a chat and ask for it on a made-up card — would add that step
   (the card shows in the chat with the document), and the one without the site allowed (Claude says it couldn't,
   gives the card's link and says where to allow the site).

After: `bin/rails runner 'Organization.find_by!(slug: "estancia-de-prueba-mcp").destroy'`.
