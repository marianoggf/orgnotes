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
   → Signed out, it goes to "Entrar" first and comes back to it after signing in.
   → One quiet centred card: Claude's sparkle in the AI's gradient, "···", the app's lock; "Conectar Claude con
   orgnotes" on one line; "Entraste como <your email>"; three lines with a tick (see the companies and cards, create
   unpublished cards, edit with each change in the history); Cancelar and Permitir, inline, on the right.
2. Press Cancelar.
   → The browser goes to `localhost:54999/callback?error=access_denied&state=prueba` (nothing listens there, so
   Chrome says it can't connect: that's fine).
3. Run the flow as Claude Code does it, with a card made through the connector: discovery, register, sign-in,
   Permitir, code and verifier for tokens, refresh, then `initialize`, `tools/list`, `create_card` and `edit_card`
   on the made-up company (a script like the mock's self-test).
   → Every step answers as expected, and the card comes back with `"published": false` and its link.
4. Open the made-up company.
   → The card is last in the list, with its kind's pill and a quiet grey "Borrador" after it.
5. Open the card.
   → Under the title, "Actualizada hoy · Borrador". In the top row: the history clock (creating it and editing it
   left two versions), "Editar", and "Publicar" in the page's soft blue, before your avatar.
6. Press Publicar.
   → The page comes back without "Publicar" and without "Borrador"; the card is everyone's now.

TODO: try connecting a real Claude Code (`claude mcp add --transport http orgnotes http://localhost:3003/mcp`, then
`/mcp`, then ask it to note something in the made-up company) — would replace step 3's script with Claude Code itself,
and add what Claude says: that it asks when the company or the content isn't clear, ends with follow-up questions,
reminds that the card is unpublished with its link, and offers the numbered suggestions.

After: `bin/rails runner 'Organization.find_by!(slug: "estancia-de-prueba-mcp").destroy'`.
