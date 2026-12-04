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
   → Under the title, "Actualizada hoy · Borrador". In the top row: the history clock (creating it and editing it
   left two versions), "Editar", "Publicar" in the page's soft blue, and the three dots (⋮), whose menu has
   "Eliminar tarjeta" in red, before your avatar.
6. Ask Claude to delete the card.
   → It answers that it can't delete cards and that you can, from the ⋮ on the card's page, with its link.
7. Press Publicar.
   → The page comes back without "Publicar" and without "Borrador"; the card is everyone's now.

8. In claude.ai, on the account with the affari-ferrari plugin installed, a new chat:
   "/affari-ferrari Anotá en <company> una tarjeta "PRUEBA (borrar)" con una lista: pala, rastrillo, carretilla".
   This is production: delete the card from its ⋮ in the app afterwards ("se elimina con todas sus versiones").
   → It searches first, then the card shows in the chat as its form in the app: "← <company>", "Guardada <time> ·
   Borrador", Publicar. Under it, the link to the card on affariferrari.family and that only you see it.
   Ask it to add a date to the card.
   → A new form shows with the date as its own part.
   Change the title in that form and wait about 10 seconds.
   → "Guardada <time>" moves to the current minute. Asked what the card is called now, Claude reads the form ("Check
   the app on screen") and says the new title.
   In the form, change its kind from the pill, change a list item, and add a part from the + under the last one.
   → Each change saves on its own, and each save leaves a version in the card's Historial in the app ("Cambió el
   tipo · Cambió: Lista", then "Cambió: Lista"). A part added from the + and left empty isn't kept.
   Press Publicar.
   → "Publicar" and "Borrador" go away, leaving "Guardada <time>". Asked whether it's still a draft, Claude reads the
   form and says it's published, that everyone sees it, and what changed since it made it.
   In a new chat, "/affari-ferrari quiero agregar algo sobre <the card's subject> de <company>", not its title (named
   by its title, Claude reads that card and asks what to add, with no list).
   → The company's list shows in the chat, "← <company>" and "+ Agregar tarjeta" on top, each related card with its
   pill, when it changed and why it's there. Claude asks whether to add to one or make a new one, and writes nothing.
   Open the test card's row and change a list item.
   → Its form, with "← Volver" in place of the company. "Guardada <time>" moves and the app has the change.
   Press "← Volver".
   → The same list again.
   Press "+ Agregar tarjeta".
   → claude.ai asks whether "affari-ferrari" may send Claude a message, "Hacé una tarjeta nueva con esto.", with
   Decline and Allow once.
   TODO: try Allow once on that ask — would add what Claude does with it (asks what to put in the new card, or makes
   one).
9. Still in claude.ai, "/affari-ferrari-local ¿Qué empresas hay?", with Claude Desktop open on this Mac and nothing
   on the port its config gives the local connector. The port is the one in `mcp-remote`'s URL in
   `~/Library/Application Support/Claude/claude_desktop_config.json` (3007 here), fixed when Desktop starts it: plain
   `bin/dev` (port 3000) isn't seen, and neither Claude nor the skill can pick another port in the chat.
   → The call fails ("fetch failed") and Claude says the local connector doesn't answer; it doesn't use production.
   Start the app on that port (`bin/dev -p 3007 -P tmp/pids/mcp-3007.pid`) and ask again, then ask it to create a card
   in the made-up company and add a date.
   → The tools run "Linked to <this Mac>", the companies are the local ones, and the card's link goes to
   localhost:3007. No form shows in the chat: only text.
   In a new chat, "/affari-ferrari-local quiero agregar algo sobre <that card's subject> de <made-up company>".
   → Claude asks in text whether to add to one of them or make a new one. No list shows, though its answer still
   says to open one "ahí arriba".
   In the same chat, a question about "Affari Ferrari" without "local".
   → It uses affari-ferrari, production.
   TODO: try a second ask after the first one fails, then the app on 3007 and Settings → Developer → Restart on
   affari-ferrari-local in Claude Desktop — would add that after a failure the local connector can stop and show as
   unavailable, and that starting the app is then not enough without that restart.

TODO: try "/affari-ferrari-local quiero agregar algo sobre …" in Claude Desktop, where claude.ai shows no list — would
add whether Desktop shows the company's list and the card's form for the local connector.
TODO: try installing the plugin from Claude on an account that doesn't have it (Plugins → + → Add marketplace →
marianoggf/affari-ferrari → Install → Connect) — would add the steps that install it and use /affari-ferrari, and
replace adding the connector by hand.

After: `bin/rails runner 'Organization.find_by!(slug: "estancia-de-prueba-mcp").destroy'`.
