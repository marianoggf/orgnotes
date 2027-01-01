# Decisions

Every design decision so far, in order, with what was rejected along the way. Quotes are the user's own words,
typos included. The options pages behind each pick are in `explorations/` (open one, `?o=N` selects option N).
All of this happened on 2026-11-26.

Paths like `explorations/`, `seed/` and `app/` below are in `~/Projects/personal/orgnotes-data/`, outside the repo
because they hold the real data; the prototype's `app/` is `prototype/` there.

## 0. The brief

> "I want to create a new app. Nothing related to snel. I'm thinking about something to store information about a
> set of companies. It should have a main page with the name of the companies, and when clicked on one I should het
> a main page of that particular company with some data from the DB. Create an nice but not noicy hardcoded HTML to
> reflect this idea. We will grow from there"

- Two pages: a list of companies, and a page per company.
- Hardcoded data shaped like what a DB would return.
- **Light theme always** (said on the first options round and kept since).

## 1. List page: "Hello" header + "Big & airy" list

- **Round 1** (`explorations/companies-alternatives`, 10 options): asked for "way more friendly, but not noicy".
  **Picked 2, "Hello list"**: a greeting headline, a round search, a roomy list with round pastel avatars and an
  industry pill.
- **Round 2** (`explorations/companies-alternatives-2`, 11 options): "Use it as base, keep the heaeder".
  **Picked 11, "Big & airy"**: larger rounded-square avatars (56px), bigger names, more space, in one soft shadowed
  panel.
- Result: "Hi there 👋 / Which company are we looking at?" (the greeting is now the sky's, decision 27), a round search (gone since decision 67), then rows with a monogram (or the logo
  if the company has one), name, tagline, industry pill and chevron.

## 2. Company page: "Cover" profile

- **Round 1** (`explorations/company-page-alternatives`, 10 options). **All rejected**:
  > "These are all too formal or serious, and/or noicy."

  What made them "formal": labelled fact grids (Industry / Headquarters / Founded), bordered panels, "About" and
  "Activity" headings, big-number tiles.
- **Round 2** (`explorations/company-page-alternatives-2`, 10 options), friendlier.
  **Picked 9, "Cover"**: a profile card with a soft cover strip and the avatar on its edge.
- Facts became a plain sentence (`summary(c)`, e.g. "A software company from Toronto, CA. Started in 2016, now
  about 140 people. Currently at Series B."). Sections got friendly names: *What they do, Lately, Who to talk to,
  Your notes*.

## 3. Cover: image if there is one, colour if not

> "I like the idea of the light blue part here to be an image if loaded, if not a color or mix of colors. All
> alternaves must allow me to switch between image and color/s"

- **Cover round** (`explorations/company-cover-alternatives`, 11 options). **Picked 3, "Mesh"** (image shown as
  is, colour as soft pastel blobs).
- **Logo position:**
  > "Make the cirle to: have the top half over the image, and the other half below it."

  The 72px circle sits exactly half on the cover (`margin-top: -36px`), with the name beside it.
- **Colour fallback round** (`explorations/company-cover-colour-alternatives`, 11 options).
  **Picked 1, "Blend"**: a plain diagonal blend from the company's pastel to the next hue's
  (`linear-gradient(120deg, var(--h-bg) 10%, var(--h-bg2) 90%)`). Mesh was dropped.
- The cover is 130px tall.

## 4. Changing the logo and the cover

> "similar to linkedin, when clicking on the circle it should allow me to change the image. If no image, then the
> initials (ot two letters, we will figure that out later). Same with the portrait image."

- With no logo the circle shows the initials. With no cover image the cover shows the colour blend.
- Options round: `explorations/company-image-sheet-alternatives` (11 options). Then:
  > "Don't show the change icons. The modal should when the image is click, as simple as that"

  So: **no hover hints** (no camera overlay, no "Change cover" pill). Clicking the circle or the cover just opens
  the modal.
  *Later reversed by the user in 11:* a small pencil now shows on hover, and the click still opens the same modal.
- > "For the modals: remove this idiotic texts. The buttons should be normal, like inlike, not full widht"

  So: **no helper sentences** in dialogs, and **inline buttons, never full width**.
- The modal shows a big preview (168px circle, or a 150px cover), *Remove* on the left (red ghost, only when there's
  an image) and *Upload image* / *Change image* (primary) on the right. Drag-and-drop works too.

## 5. The modal: one for the whole app

> "It's currently a piece of shit. The uglies modal I've every seen since CSS is a thing. Even the interaction is
> broken. … Think of this as "the modal" the app will use"

- What was broken: clicking the preview opened the file picker, the modal re-animated whenever its content
  changed, there was no close animation, the page scrolled behind it, focus went missing, and a drag that ended
  outside closed it. All of it was fixed by rebuilding on native `<dialog>` (see README, "The modal").
- **Round** (`explorations/modal-alternatives`, 11 options).
  > "Use …?o=2 but for the overlay use …?o=1"

  **Picked 2, "Footer band"**: radius 18, width `min(460px, 100vw - 32px)`, a hairline under the title, the buttons
  on a pale band (`#fafaf7`) at the bottom.
  **With the backdrop of 1, "Soft & round"**: `rgba(40,35,20,.2)` plus `backdrop-filter: blur(4px)`.
- It opens with a fade, a small lift (translateY 8px) and a scale from .98. Under 560px it's a bottom sheet.

## 6. Cards stacked in one column

> "the problem with this distribution is that it looks nice and armonic because of the texts inside. Make it one on
> top of the other instead"

- It was two columns (What they do + Lately on the left, Who to talk to + Your notes on the right), which only
  balanced because of this particular text. Now it's **one column** (`.stack`, 20px gap).
- *Replaced by 10:* the company page now lists entries as rows, and a card in full is on its own page.
- The text inside the cards lines up with the profile text above (32px padding, 20px on phones).

## 7. Edit pencil on each card

> "When hovering each of those cards an edit icon shoud show in the top right side"

- A pencil (34px round button) in each card's top-right corner, shown on hover or keyboard focus, and always shown
  on touch screens. Hovering it gives a soft pastel circle in the company's colour.
- **Clicking it does nothing yet**: what editing looks like hasn't been decided.
- Since 10 it's on the entry's show page, not on the company page.

## 8. Adding a card: "Top right"

> "to add a new card. idk where to put it would adding noice. The idea is to make this flexible. No card is required
> or added by default. Any card can be edited or removed. The edited menu will be defined later"

- **Round** (`explorations/add-card-alternatives`, 10 options plus "Now"; the page has a Cards: All | Some | None
  switch, because a company may have no cards at all).
- The user asked which of 5 (floating +) and 6 (top right) was better. My reasoning, which they accepted:
  - 6 reuses the page's existing control row, so nothing new is added.
  - Its label says what it adds.
  - It never covers content or competes with the card pencils.
  - A floating button is a mobile, attention-grabbing pattern, so it doesn't fit.
- **Picked 6, "Top right"**: "+ Add a card" across from "← All companies", in the same white pill (`.page-top` row).
- **It does nothing yet.** Open: the new card probably lands at the bottom, so scroll to it and open its editor.
  Also open: a floating + on phones only (under 560px), proposed but not confirmed.

## 9. New card page: "Types on the side", with draggable parts

> "Generate the New Card menu. The idea is to get a generic place to add info as flexible as possible."

- **Menu round** (10 options: a kinds grid, a quick menu, a blank card, name first, search & create, building
  blocks, ideas, a side drawer, an inline strip, just type). **None picked**:
  > "It should be a new page. And it should be a "type". U should be able to treat these types as things u can add
  > it to the card"

- So "+ Add a card" goes to its own page, `#/company/<id>/new`, and a card is a name plus parts, each part of a
  type: Text, List, To-dos, People, Dates, Links, Numbers, Pictures.
- **Page round** (`explorations/new-card-alternatives`, 10 layouts of that page; "Example" in the bar switches
  between a half-built card and an empty one).
  > "Use …?o=2 but the sections should be arrangeables (dragable)"

  **Picked 2, "Types on the side"**: the types in a white column on the left (icon tile in the company's pastel plus
  the name), the card being built on the right, as it will look (replaced by a + between parts, decision 46). **Plus dragging**: each part has a grip on its left
  (shown on hover) to drag it into any order; the others slide out of the way. ↑ ↓ on the grip move it too.
- *Save card* adds the card at the bottom of the company page and scrolls to it, with a short pastel ring.
- > "Allow to add videos too"

  A **Videos** type, after Pictures: upload or drop video files; in the editor each shows its first frame with a
  small play badge, and on the saved card it plays with the browser's controls (up to 560px wide). Dropping files
  works on Pictures too.

## 10. Entries on the company page: "Find", without the type filters

> "There will be a lot of entries per company (I call entry to each card). So idk how we should display them in the
> company page. […] once one is click, it should go to a "show" page to see the card with full details. Also, users
> should be able to order the cards by drag n dropping or similar"

- **Round** (`explorations/entries-alternatives`, 10 options plus "Now", on Northwind with 18 entries): rows, tiles,
  previews, top three in full, chips, profile on the side, find, table, colour tiles, an arrange mode.
  > "Let's go with …?o=7 […] without" the row of type filters (Text, List, To-dos…)

  **Picked 7, "Find", minus the type filters**: a search box ("Find an entry") above one white panel of rows, like
  the companies list. Each row: an icon tile for its first part's type, the name, one line of it (its first text, or
  its first part's lines), when it changed, ›. Typing narrows the rows to the entries whose name or contents match;
  none left shows "No entries match “…”."
- **Every card is an entry**, the four built-in ones included: What they do, Lately, Who to talk to and Your notes
  are made from the company's fields when the page loads, then come the company's own entries. Northwind got 14
  made-up ones (Case study, Contract, Funding…) so the page shows what "a lot" looks like.
- **Clicking a row** opens its show page, `#/company/<id>/entry/<entryId>`: the entry in full in one card, "Updated
  …" under the name, the pencil, and "3 of 18" with ‹ › to the entries before and after.
- **Reordering**: drag a row with the mouse from anywhere on it (a click still opens it), or by the grip on its left
  (shown on hover, and always on touch screens); ↑ ↓ on the focused grip. The order is kept on the company.
- *Save card* on the new card page adds the card as the last entry and scrolls to it, with the pastel ring.

## 11. Editing the profile: pencils on hover and a details form

> "On hover, make a small edit icon to the circle to it's more claer that is editable on click. Same with the portrait
> picture. Also, add something to make this part (text part) editable. Generate a modal with a form for those values"

Asked for directly, with no options round.

- **The cover and the logo circle** show a small white round badge with the same pencil as the cards when hovered
  (or focused with the keyboard). It's a cue, not a new button: clicking anywhere on them opens the image editor as
  before. This reverses "Don't show the change icons" from 4, at the user's request.
- **The profile text** (name, tagline, summary, website) gets the cards' pencil in its top-right corner, on hover.
- **The form** opens in the app's modal, titled "Details": Name and Tagline full width, then Industry · City, Founded ·
  People, Stage · Website in pairs (one column on phones). Industry and Stage suggest the values other companies
  already use. Enter or *Save* saves; the summary sentence updates from the fields, and "Updated" becomes today.
- Then: the circle 72px → 104px ("Make that circle bigger"; 84px on phones).
- > "Initials, Name, title, subtitle and instead of an URL make it "badge text""

  So the form became exactly what the profile shows: **Initials · Name** on one row, then **Title**, **Subtitle** (a
  box that grows) and **Badge text**. The subtitle and badge are now free text: they start as the old sentence and
  the website, and the badge is no longer a link (no ↗). Industry, city, founded, people and stage stay in the data
  (the list page uses them) but aren't in the form.

## 12. You: "Avatar, top right"

> "this app will handle users. Don't worrie about the login and all that for now. Just focus on /html-alternatives on
> how to handle the user button to go the settings, logout, etc. […] starting on the home page"

- **Round** (`explorations/user-menu-alternatives`, 10 options plus "Now"; its `source/` has the files to rebuild it):
  1 avatar top right → menu, 2 your name in the greeting ("Hi Mariano ▾ 👋") → menu, 3 a name pill top right → menu,
  4 avatar at the end of the search row → menu, 5 a floating avatar in the bottom-left corner → menu opening upward,
  6 avatar → the app's modal, 7 avatar → a side panel from the right, 8 avatar → straight to a settings page,
  9 no button, a quiet footer line ("Signed in as … · Settings · Log out"), 10 a thin top bar on every page with the
  avatar on the right.
  > "go with 1 […] but save the alterivatives just in case"

  **Picked 1, "Avatar, top right"**: a 36px circle with your initials in the app's soft blue (`--accent-soft` /
  `--accent`), at the top right of the home page across from "Hi there 👋". It opens a small white menu under it,
  right-aligned: your name and email, Account, Settings, a hairline, Log out. The others are kept in the exploration.
- **Settings page** (`#/settings`): a stand-in with you and a *Log out* button, until settings are designed. Account
  and Settings both go there. Log out does nothing yet. The user is made up (Mariano Gonzalez, mariano@example.com).

## 13. Todo en español

- The user asked for the whole app in Spanish, the UI and the content (the hardcoded companies and their entries).
  A direct ask, so no options round.
- The code stays in English: variable names, comments, ids. Company names, people's names, cities and websites stay
  as they are.
- Argentine Spanish, using "vos" where the app talks to the user, in the same friendly but quiet tone.
- Key word choices: a card is a *tarjeta* and an entry is an *entrada*; the home header is "Hola 👋 / ¿Qué empresa
  vamos a ver?"; the company page's button is "+ Agregar tarjeta"; Log out is "Cerrar sesión". The built-in entries
  are "A qué se dedican", "Últimamente", "Con quién hablar" and "Tus notas".
- Dates and numbers use the `es` locale ("15 ene 2027", "1.200 personas"); the summary reads "Una empresa de
  software de Toronto, CA. Fundada en 2016, hoy con unas 140 personas."

## 14. You on every page: "Far right"

> "the same thing for other pages in general" (on the company page's screenshot)

- **Round** (`explorations/user-menu-pages-alternatives`, 10 options plus "Now", home only; its `source/` rebuilds it):
  1 the same avatar at the far right of every top row, 2 far left before the back pill, 3 a slim app bar on every
  page, 4 a small avatar inside the back pill, 5 floating in the bottom-left corner, 6 only on home and settings,
  7 one pill holding "+ Add a card" and the avatar, 8 like 1 plus a thin bar that slides in on scroll, 9 a footer
  with your avatar and name, 10 a "MG Mariano ▾" name pill.

  **Picked 1, "Far right"**: the same 36px avatar and the same menu as home, at the end of the top row on the
  company page (after "+ Agregar tarjeta"), an entry (after "N de M ‹ ›"), the new card page (after "Guardar
  tarjeta") and settings. The back pill takes the slack, so the rest stay together on the right.
- On narrow phones the top row stays on one line: the pills don't wrap, the back pill shortens with "…", and below
  420px an entry's "N de M" is hidden (‹ › stay).

## 15. Editing an entry

> "Está el botón para editar, pero no hace nada"

A direct ask, so no options round. The pencil on an entry's page opens the same page as "+ Agregar tarjeta", at
`…/entry/<id>/edit`, with the entry's name and parts filled in. Parts can be changed, added, moved and removed as
when creating one. Saving replaces the entry, marks it updated today and goes back to its page, which flashes like
a new card. The back pill goes to the entry's company, as on a new card's form: pointing to the entry repeated the
title just under it. > "Que cambie para que sea para volver a ver la empresa"

## 16. The real companies, and what came with them

The made-up companies gave way to the user's four real ones: Aldebaran S.A., Altair S.A., Construcenter S.A. and
Crisnama SAS, 37 entries in all. A separate agent built them from six WhatsApp groups and the user's email, in a
copy of the app (`seed/`; its brief is `seed/BRIEF.md`, its change log `seed/CAMBIOS.md`). The user then went through
its changes one by one, mostly with "elegí vos":

- **In:** no more built-in entries made from `about`, `activity`, `people` and `notes` (every entry is stored as
  one); `cuit`, `legalName` and `address` on the company, as data only; `founded`, `employees` and `hq` may be
  missing; two new part types, **Documentos** and **Lugares**; the four real companies, with Northwind removed
  ("Sacá Northwind").
- **Also in, because the real entries need them** (the user's answers stopped before these four): pictures open big
  in the modal, a picture can carry a caption (shown only as the modal's title), videos are 320px tall and show
  their first frame, and Numbers has wider columns so amounts in pesos fit.
- **Later** ("Vemos luego"): generating the app's data from the MDs. For now the data is a copy of what the seed
  generated, with the file paths pointing at `../seed/empresas/`.
- **Asked, not settled:** how a document opens. Today it's a new browser tab.
- Editing an entry (15) was extended to the new types, and keeps a picture's caption.
- **Not taken** from the agent's suggestions: people shared between companies and a sources field on each entry,
  which go against company → entries → parts; and an Audio type, since audio isn't uploaded for now (the audios were
  transcribed into the entries instead).

## 17. AI is the main feature: the plan, and the first proof of concept

> "Quiero que esto use IA y mucha."
> "Todo esto de la AI es lo más importante de todo, es un feature que la app va a tener."

AI is designed for the real app (Rails, a server, users), not for this prototype. What the user decided:

- **Users:** every user has the same permissions, for now. The database is backed up every night, keeping the last
  30 backups.
- **What the AI may do, for the MVP:** read only (the equivalent of show and index). It never saves, edits or
  deletes. Its way of writing is the card form: it fills the form in, for a new card or one being edited, and
  **the user is the one who saves**.
  > "La idea es que se abra un micrófono y le puedas dar indicaciones como agregá un checklist con <información
  > hablada>, pero también cosas como agregá una lista de tareas basada en una imagen, y que el agente abra algo
  > para que el usuario suba un archivo […] El usuario es el que tiene que guardar."
- **Search:** you write what you're looking for and press Enter or a send button; it shows the likely entries,
  most likely first, ideally few. It reads the entries' text only, and looks inside documents, pictures and audio
  only when the text clearly isn't enough.
- **Order of work:** first a proof of concept of the form assistant in this HTML (below), then the Rails app.
- Proposed and not confirmed: Hotwire for the front; an MCP connector, so the same read actions work from a Claude
  session or another AI. (Hotwire was taken in 19. The connector came with decision 58, and it writes: it creates
  cards, unpublished, and edits them, each edit a version.)

**The proof of concept** (a direct ask, no options round): on the card form, under the card, a bar with a
microphone, a place to type ("Decime qué agregar o cambiar") and a send button. A click on the microphone listens
(Chrome's speech recognition, in Spanish); a pause or a second click sends. Claude then fills in the form through
tools: set the title; add, replace, remove and move parts; ask for a picture or a PDF (its question shows in a
small bubble with an upload button), read it and attach it; and read the companies' entries. Its one-line answer
shows in the bubble. The bar stays at the bottom of the window on a long card.

Follow-ups after the first real run (2026-11-26):
- It knows the whole company: its profile and every entry go in the prompt, so it doesn't ask what the app already
  has. > "que se cargue con el contexto de todas las tarjetas de la empresa así no pasan estas preguntas"
  It may also use general knowledge that isn't about the company (the cattle breeds of a region); facts about the
  company it never makes up.
- It's a chat widget like Intercom's, "desde el circulito que se abre con el click en adelante": a round button in
  the bottom-right corner (the company's colour, a sparkle icon) opens a panel headed "Asistente" with the
  conversation and, at its foot, the microphone, the text box and send. Your messages on the right in the company's
  colour, its answers on the left, a typing indicator while it works, the upload button inside its bubble. The
  panel opens by itself when it answers; the round button (an × while open), Esc or a click outside it closes it,
  and the conversation is still there when it opens again. On phones the panel takes the width of the
  screen. > "Que la conversación sea como en widget de Intercom. Cosa de que se pueda ver como un ida y vuelta."
  Saving the conversation is for later; today it ends when you leave the form.

- It searches the web (Anthropic's server-side `web_search`, up to 5 searches per instruction, located in Argentina)
  for anything current or uncertain: prices, regulations, public data. > "Y cómo que no tiene acceso a Internet?
  Estamos todos locos?" Reading the web is reading, so it stays within the read-only rule.
- The same widget is on each company's page, to ask about the company as a whole ("¿cuántas vacas tiene?", "¿a
  cuánto está el novillo?"). There it only answers: it knows the company's profile and every entry, searches the
  web, reads files you upload when it asks for them, and can read other companies. It names the card where it found
  something and says plainly when the entries don't say. > "Que el widget también esté en estas páginas de
  compañías pero para que se hagan consultas sobre la compañía en su conjunto"
- In the Rails app it is on each card's page too, the same one as the company's: > "El widget debería estar en los
  show también". There it reads "Preguntame sobre esta tarjeta" and knows which card is open: each message sent
  from the page starts with the card's id and title in `<open_card>`, the way the form sends `<card>`, so "esta
  tarjeta" or "esto" means it. It answers about that card first and about the rest of the company when the
  question goes beyond it. Picked over keeping the card on the conversation (a new column, and a cached prompt per
  card instead of one per company).
- On screen a topic is always a *tarjeta*, the same word everywhere: the search's "nothing matches" line said
  "entrada" and now says "Ninguna tarjeta coincide". The code keeps `Topic` (decision 18): it names the concept,
  "tarjeta" names how it looks.

It calls the Claude API from the page itself, with a key typed once on the settings page and kept in the browser.
That's only acceptable here, in a local prototype: in the real app the key and the calls live on the server.

## 18. Names for the three concepts in the Rails app

No DDD layers: plain Rails, logic in the models, Hotwire for the front. The three models are named
**`Organization` → `Topic` → `Block`** (today's company → entry → part), picked from a table of 10 alternatives for
each. The user chose "org" over the proposed `Society`: > "Creo que org es mejor. pero estoy de acuerdo con los
otros dos". These are the names for the Rails code; the prototype's code and the words on screen ("Empresas",
"tarjeta") haven't been renamed.

## 19. Code structure for the Rails app

Plain Rails 8, logic in the models, REST controllers, Hotwire. What the user decided while reviewing the proposed
structure (2026-11-26):

- **Known patterns only.** > "Usá patrones conocidos." Nothing invented for the sake of fewer files.
- **Simple, without losing good practices.** Nothing is added before its feature is built (`Search` and its
  controller come with the search), and no abstraction with a single use (no `Searchable` concern: `Topic#plain_text`
  and a `plain_text` per block type).
- **Blocks are STI subclasses**, one per type (`Block::Text`, `Block::Todo`, …), content in a `jsonb` column.
  > "Me gustaba lo de las subclases." The date type is `Block::Event`, since `Block::Date` would shadow Ruby's `Date`.
- **PostgreSQL**, not SQLite. The nightly backup is a `pg_dump`, keeping 30.
- **As few gems as needed:** what Rails 8 ships, plus `pg` and `anthropic`. Ordering is an own `Positionable`
  concern (used by `Topic` and `Block`), not a gem.
- **The assistant** follows the usual shape: `Assistant::Conversation` and `Assistant::Message` as tables, a
  `Prompt` class, and one class per tool under `assistant/tools/`.
- "Guardar tarjeta" is `topics#update`; reordering is an `update` with the new position. No extra controllers.
- **Everything in the code is in English**, the project's name included; only the on-screen texts are Spanish
  (`es.yml`). > "everything related to the code, even the project name, must be in english"
- **Sign-in is Google only**, no user/password (`omniauth-google-oauth2` + `omniauth-rails_csrf_protection`), with a
  list of allowed emails. The Claude key goes in the Rails credentials.
- **Drafts:** a new topic is a draft in the database that the assistant edits and only the user saves.
- **Minitest**, a new folder under `~/Projects/personal` and a new GitHub repo. The assistant's tools are six:
  `read_organization`, `request_file`, `set_title`, `add_block`, `replace_block`, `remove_block`.

## 20. Building the Rails app: decisions made along the way

Made while building the app from `docs/PLAN.md` (2026-11-27), with nobody to ask: in each case the option closest
to the prototype and to the sections above.

**Data and import (step 1)**

- **A picture, video or document block holds several files**, as the prototype's parts do (the seed has parts with
  up to six pictures). (Pictures and videos changed with decision 44: one file each.) Its content is rows of `[blob_id, label]`: the label is a picture's caption, a document's
  name, and empty for a video. The rows give the order; the files are the block's `has_many_attached :files`.
- **An organization's colour is stored** (`hue`, 0 to 5) and given in the order organizations are added, so the
  four real ones get the prototype's colours (it picked them by position in the alphabetical list).
- **"Actualizado" moves only when something is edited**: attaching a logo, a cover or a file doesn't touch the
  record (`touch_attachment_records = false`), and reordering renumbers positions without touching `updated_at`.
  The prototype behaved the same way.
- **Dates from the seed are kept as noon** in Buenos Aires time, so a day never slides to the one before.
- **Running the import again** leaves an organization that's already there (by slug) as it is, and an entry that's
  already there (by title within its organization) too; anything new is added after the rest. So it never
  duplicates and never overwrites what was edited in the app.
- **Ruby 4.0.10** instead of 4.0.9: Brakeman fails CI on a critical CVE in 4.0.9.

**Signing in (step 2)**

- **The allowed emails live in `config/application.rb`** (`config.x.allowed_emails`): the list isn't a secret, and
  it reads better there than in the credentials. Mariano's, and since MAR-32 Cris's, Nati's and Mauri's Google
  accounts, so they can get in when they sign up.
- **Google's email must be verified**, and Google always asks which account to use (`prompt: select_account`).
- **The sign-in page** is one quiet centred card (option 9, "Private", picked from a page of alternatives): a small
  lock in a soft accent circle, "Entrar", and a muted "Solo para la familia" under it, then the full-width dark
  rounded "Entrar con Google" button with the Google "G". It says who the app is for rather than greeting, since
  nobody is known yet. The tab keeps "Entrar · Empresas". Since MAR-62 it says "Ingresar" (the tab too), and
  "Solo para la familia" is gone: the lock says it is private on its own. Until the Google client is in the credentials it says so
  in one muted line instead of showing the button.
- **Signing in locally** uses OmniAuth's own developer strategy, registered in development only: the sign-in page
  shows a second button, "Entrar como marianoggf@gmail.com (desarrollo)", which goes through the same callback and
  the same allow list as Google.
- **`config/master.key` is no longer tracked.** It had been committed with the app; it's ignored now (see the
  handoff for rotating it).

**Screens (step 3)**

- **The card form saves as you type.** Each block is its own small form, saved in the background half a second
  after the last change (files right away), so the draft in the database is always what's on screen: that's what
  the assistant reads and edits. "Guardar tarjeta" waits for anything still being saved, then saves the topic.
- **"+ Agregar tarjeta" and the pencil create the draft** (a POST, then the form), and a draft left untouched is
  used again next time, so opening the form and going back leaves nothing behind. Editing a topic reuses the copy
  left from a previous unsaved edit, if any.
- **Saving an empty draft throws it away**, and saving an emptied copy leaves the original as it was (the
  prototype's "emptied out, it stays as it was").
- **A new topic, once saved, goes back to the organization's page**, scrolled to it with the pastel ring; an edited
  one goes back to its own page, which flashes. As in the prototype.
- **The organization's colour on its cover, logo and modals** works as in the prototype. After uploading a logo
  or cover the page reloads with it, and the modal closes (the prototype kept it open on the new image).
- **Pictures, videos and documents keep their original files**, with no thumbnails: Active Storage variants need
  libvips, which wasn't installed here then (the Dockerfile has it). Fine for a handful of pictures per topic. Logos,
  covers and people's pictures got their lighter copy later (98).
- **Settings** is the prototype's stand-in minus the API key field (the key is on the server now): who you are and
  "Cerrar sesión".
- **Dragging rows** follows the pointer on the whole window, not only on the row: moving the row in the page drops
  its pointer capture, which in the prototype could lose a drop.
- **Sortable, autosave, upload and the rest are small Stimulus controllers** written for the app; no JavaScript
  library was added.

**The assistant (step 4)**

- **The loop is written out, not the SDK's tool runner.** `request_file` has to stop the run until the user
  uploads a file in a later request, and the conversation has to be stored message by message; the runner runs
  everything in one call. Each tool is still one class (`app/models/assistant/tools/`), and the loop lives in
  `Assistant::Conversation#reply_to`, run by `Assistant::ReplyJob`.
- **The six tools of the plan**, no more: `read_organization` and `request_file` everywhere, plus `set_title`,
  `add_block`, `replace_block` and `remove_block` on a draft. The prototype's `move_part` and `attach_file` are
  not there (`add_block` takes a `before`), so a file the assistant reads isn't attached to the card by it; the
  user adds it in a Pictures or Documents block.
- **Each message on the form carries the card as it is** (`<card>…</card>`), as in the prototype, since the user
  also edits by hand; everything still being saved on the form is sent first.
- **Requests:** Claude Opus 5.5 at `low` effort (as the prototype), adaptive thinking (the default), the system
  prompt cached and the conversation cached after it, web search located in Argentina, and the server-side
  fallback for a refused request (`fallbacks: "default"`).
- **A draft has one conversation per user**, kept with it and moved to the topic when the copy is saved; reopening
  the form shows it. **On an organization's page every visit starts a new one** (the prototype's "it ends when you
  leave"), all stored.
- **Uploaded files are kept as attachments** of the message and sent as base64 each time; pictures go as JPEG,
  2000px at most, converted in the browser as in the prototype.
- **When a run fails** (an API error, a refusal, an answer cut off), what it added is kept but no longer sent, and a
  bubble says what happened; what the user said stays on screen.
- **One message at a time**: the box doesn't send while the assistant is working (the prototype queued them).

**Backups (step 5)**

- **Where:** `~/orgnotes-backups` by default (outside the app, since they hold the real data), or
  `ORGNOTES_BACKUP_DIR`. One folder per backup, named by its time, with `database.dump` (`pg_dump`, custom format,
  primary database only) and `storage/`.
- **Files are hard-linked to the previous backup** when it already has them (stored files never change), so each
  backup is complete on its own without thirty full copies of every picture and video.
- **Nightly at 3am** through Solid Queue's recurring tasks, in production only; in development it runs by hand.
- GitHub CI's PostgreSQL is pinned to 17, the version used here and in production, so `pg_dump` in the tests
  matches the server. The production image's `postgresql-client` comes from the Ruby image's Debian 13 (trixie),
  which ships 17: `pg_dump` can't dump a server newer than itself.

## 21. The Rails app is started: orgnotes

- Name: **orgnotes**, in `~/Projects/personal/orgnotes`, private repo `marianoggf/orgnotes`. The first commit on
  `main` is the bare Rails 8.1 app (PostgreSQL) plus `CLAUDE.md`, `docs/DECISIONS.md` (a copy of the planning
  folder's decisions) and `docs/PLAN.md`; the rest is built by an agent on the `build-app` branch, in a Herdr worktree
  (`~/.herdr/worktrees/orgnotes/build-app`).
- The real data is loaded by a rake task (`import:organizations[<folder>]`), not by seeds: seeds are for setting up
  any environment. For now the seeds call the same importer on `~/Projects/personal/orgnotes-data/seed`, and do
  nothing when it isn't there. > "make the seeds create the same data as that rake task, I will change that later"
- The Claude key is in the Rails credentials. Google sign-in waits for an OAuth client in Google Cloud Console.

## 22. Pull request descriptions: "Stakes & confidence"

Picked from 10 proposals, each one the shape of a real Smile pull request, applied to the sign-in card PR
(`~/general/pr-description-alternatives/index.html`). Option 3, from smile-shopify-app-extensions #1967:

- **Issue** (what it comes from), an optional `[!NOTE]` for the one thing not to miss, the **Stakes** and
  **Confidence** checkboxes with a line each, **Description** as bold-led bullets, **Screenshots** as a Before/After
  table, **How has this been tested?** (automated, then manual, saying what wasn't run) and **Dependencies**.
- It lives in `.github/pull_request_template.md`. The Issue section links the Linear ticket when there is one and
  says what the change comes from. Agents copy and complete the template when creating or updating a pull request.

## 23. The topics' search box looks like the AI's

> "Esto tiene que ser estilo text field para AI."

Five rounds of options on Altair's page (`explorations/search-field-alternatives` to `-5`), each built on the pick
before it:
- **Round 1** (10, the company's own pastel): a sparkle, a microphone, a composer, chips… Not picked: > "I associate
  this purple mix with AI interactions. Try again but with those colors." The colours come from the user's
  reference, a round sparkle badge: blue `#6387d9`, violet `#7c74d9`, lilac `#b099ef`.
- **Round 2** (10, in those colours): **picked 1, "AI badge"**: a gradient circle with a white sparkle at the start.
- **Round 3** (5, a subtle gradient in the field itself): **picked 2, "Fade from the badge"**: a pale blue-to-lilac
  tint behind the badge, fading to white by the middle.
- **Round 4** (10, "animated, like a subtle wave"): **picked 4, "Shimmer"**: a sheen that crosses the field.
  > "But more suble"
- **Round 5** (10, calmer): **picked 2, "Fainter"**: the same sheen at half the strength, every 6 seconds. It stops
  for people who ask their system for reduced motion.
- **Round 6** (10, `~/general/ai-field-alternatives`): > "siento que la estética del textfield para ai está medio
  cargado". **Picked 1, "Plain white", with the tint of 8, "Smaller badge"**: the badge stays, the sheen goes, the
  tint is half as strong and fades out by the middle, and the microphone (and the × that takes its place while the
  assistant works) is a plain grey icon that turns violet on hover. Listening still turns the microphone into the
  gradient, so the colour shows up when something is happening.

The placeholder is "¿Qué tarjeta estás buscando?" (it was "¿Qué estás buscando?" until the microphone came in). The send arrow the options had is left out until AI search exists
(decision 17 describes it): today the box only narrows the list as you type, and an arrow with nothing to send
would be a button that does nothing.

**The AI has its own colours**, the same blue-violet-lilac on every company, an exception to the company pastel
rule below. The assistant's widget wears them too: > "Usá esos colores del textfield para el widget, pero sin
animación." The round button and the messages you send are the gradient with a white sparkle, the panel's header
has the field's blue-to-lilac tint, and the rest of the panel (the replies, the microphone, the focus ring) takes the
violet. No sheen: the widget does not move on its own.

## 24. One colour for every company; the logo and the cover pick their own

> "quiero que este color violáceo sea el mismo para todos. Excepto para el círculo. Y que hayan 5 opciones acá para
> el color del círculo como con radio button y la última que sea para subir una imagen. El botón tiene que ser para
> guardar. Lo mismo para el portrait, pero todos tienen que defaultear al mismo color"

A direct ask, so no options round.
- **Every company page has the same soft blue** (Aldebaran's: `#e2ebfa`, `#2f5aa8`, `#f3f7fd`): the entry tiles, the
  badge, the buttons, the assistant's round button. Each company no longer gets its own colour by the order it was
  added.
- **The logo and the cover keep a colour of their own.** Their editor shows the preview, then five choices like
  radio buttons: four colours (blue, lilac, green, peach) and, last, an image. Picking the image opens the file
  picker, and a dropped image is picked too. Nothing is saved until **Guardar**. Saving a colour removes the image
  there was, so "Quitar" is gone.
- A cover's colour blends into the one before it in that list, so blue, the default, is blue into peach.
- Every company starts again from blue, for both: the migration drops the old `hue` and adds `logo_hue` and
  `cover_hue`, both defaulting to the first colour. Uploaded logos and covers stay.

## 26. Instructions for the assistant from a field under the card

> "Quiero que haya un text field del estilo del otro (que ese sea como un componente reusable, así si hago cambios
> esteticos acá, impacten en la otra página). No se donde ponerlo, pero va a ser donde el usuario le de
> indicaciones al agente."

Six rounds of options on a new Aldebaran card (`explorations/card-ask-*-alternatives`), each built on the last:
- **Where** (10 places): **picked 2, under the card**, so it follows the card as it grows.
- **How it answers** (10 simulated flows): **picked 6, "Steps as it works"**, but ending like 3, with the changes
  shown first and "¿Lo dejo así?" (Descartar, Aplicar) instead of a "Listo… Ver pasos" line.
- **That mix** (10): **picked 2, "One line that turns"**: one bar under the field says the step it's on and then
  asks. Plus 10 of an earlier round, "Writes in front of you", faster: the assistant types its changes into the
  card. Then: some without Aplicar.
- **Last round** (10): **picked 3, "Descartar fades away"**: what it writes stays; the bar says what it did with
  only Descartar, and leaves after 6 seconds (a line under it runs out). > "que se desaparezca (con el efecto ese)
  apenas el usuario edite el contenido": it also leaves as soon as the card is edited by hand.

How it works:
- **One component** (`shared/_ai_field`): the badge and the tint of decision 23. The search on an
  organization's page and this field both render it, so a change to its look shows in both.
- **Its own conversation.** The field talks to the draft's second conversation (`instructions`), apart from the
  widget's, so its answers don't open the widget and its messages don't show there. The widget stays as it was.
- **The bar**: nothing when it's sent, then one step per tool the assistant runs ("Le pongo título…",
  "Armo una lista de tareas…"), then its one-line answer with Descartar (a question goes over the card instead,
  decision 36). It used to start with "Leo la tarjeta…", but
  there's no reading apart from the reply: the card goes to Claude with each instruction, and Claude keeps nothing
  between calls, so reading it ahead can't save the wait. > "Entonces la UI está mal. No debería mostrar nada. Solo
  quizá un loader": while it works, the field's badge shows a spinner in place of its sparkle (in every AI field,
  since they share the component). A request for a file is a question too
  (decision 36); an error shows what went wrong.
- **Typed out**: each title or block that arrives while it works is typed into the card, fast (8 ms a letter, 14
  for the title); the answer waits until the typing is done.
- **Descartar** put the card back as it was before the instruction, and its answer was asked to be a dozen words so
  it fit the bar. Both went with decision 38: the answer isn't shown, and undo (decision 35) takes back what it did.

## 27. The home page's header: "The sky greets you"

> "Ponele onda"

Three rounds of options on the real home page (`~/general/home-header-alternatives*`):
- **Round 1** (10 options): **picked 4, "La Cordillera"**: a thin silhouette of mountains with a sun behind the
  greeting, a nod to Mendoza. > "la parte del Hola! no me cierra".
- **Round 2** (10 greetings on the Cordillera): **10, "Day and night"** (the scene changes with the time of day)
  with **9, "The sun greets you"** (the greeting in a handwritten italic next to the sun).
- **Round 3** (3 options mixing them): **picked 1, "The sky greets you"**.

How it works:
- No greeting line above the question any more: "¡Buen día!", "¡Buenas tardes!" or "¡Buenas noches!" sits next to
  the sun, in a handwritten italic, and the question is the only heading.
- The part of the day is worked out on the server (`part_of_day`): day in the morning, evening from 1 pm, night
  once it's dark in Mendoza (decision 68; it was 8 pm to 6 am). Evening brings the sun down and turns it orange, and the mountains rosy; night is a moon
  and bluer mountains. The page comes with its scene drawn; nothing changes while it's open.

## 28. A microphone at the end of the AI's text field

> "Agregá icono de micrófono acá, al derecha, con toda la interacción necesaria a nivel UI/UX pero sin que realmente
> tome audio todavía." Then: "Que realmente tome del micrófono. Qué esté preparado para español argentina
> (únicamente). Que por ahora no se envíe a Claude."

- **In the component** (`shared/_ai_field`), so the search on an organization's page and the instructions under the
  card both have it, at their right end: a round button in the widget microphone's colours (pale lilac, violet).
- **The browser listens** (the Web Speech API, as in the widget), in `es-AR` only. It costs nothing and gives the
  words as they're said; a paid speech-to-text service would cost by the minute and need a connection held open
  for the same live text. Chrome and Safari have it (the audio goes to Google or Apple); where there's none, as in
  Firefox, the microphone isn't shown. Claude never gets audio, only text, so live or not costs no tokens.
- **What's said shows as it's said** ("Words arrive in colour", picked from 10 proposals on Altair's page,
  `~/general/orgnotes-live-transcript-alternatives`): the input gives way to the words, each new or changed one
  arriving in the AI's gradient and settling into plain text, so the browser's corrections show; a five-bar wave
  sits by the stop button, which pulses on the gradient. Screen readers hear "Escuchando", and the button is
  named "Dejar de escuchar" and pressed.
- **A long dictation** ("The field grows", picked from 5 proposals, `~/general/orgnotes-long-transcript-alternatives`):
  instead of the line sliding left once it's full, the words wrap and the field grows a line at a time, up to five;
  past that the oldest line goes up out of view. The badge, the wave and the stop stay on the first line. When it
  ends, the field keeps that size: the text is a one-row textarea that grows with what's in it, up to five lines
  (`field-sizing: content`, as in the widget's box), in the search and in the instructions alike. Enter still
  sends the instructions (Shift+Enter starts a new line) and does nothing in the search, which loses the native
  clear cross of a search input.
- **The wave follows the voice**: each of its five bars is one band of the voice's range (the lowest in the middle),
  read from the microphone with the Web Audio API while it listens. Without access to the sound, or with reduced
  motion, the bars keep moving on their own. **On Android too**: it gives the microphone's sound to one listener
  only, and once the wave opened it, the browser's listening (Google's recognizer) was silenced and nothing was
  written. Seen in the emulator's audio state (`dumpsys audio`: the recognizer `silenced:true` while the page's
  microphone is open).
- **Stopping**: twenty seconds without a word (it was a little over two, too short to think between phrases;
  the browser stops by itself after a few quiet seconds, so it's started again, keeping what was said), a second click or a press outside the field. The words go
  into the input after what was typed, as if typed, with the cursor at the end; the search waits for Enter, like
  everything else (decision 30). Esc
  drops what was said and keeps what was typed (and doesn't empty the search).
- **The assistant's widget uses it too**, at the panel's foot, in place of its own bar (a microphone on the left,
  the box, a send arrow): the badge, the box and the microphone at the right, as on the page. Enter sends; the
  arrow is gone, and so is the widget's own listening, which sent what was said as soon as it stopped: now the
  words wait in the box like everywhere else. While a message is out, the field breathes as under the card. Esc
  while it listens drops what was said and leaves the panel open.
- **Nothing is sent.** In the instructions field the words wait in the input; Enter sends them, as typed text.
- **No permission, or it didn't hear**: the field's placeholder says so ("No tengo permiso para usar el
  micrófono", "No pude escucharte") until the next try.
- **While the assistant works on an instruction**, the microphone is faded and can't be pressed.
- **Same round**: the search says "¿Qué tarjeta estás buscando?", and on a card's page the pencil is always
  shown, not only on hover.

## 29. One "Configuración", and your own picture

> "Solo van a poder cambiar la foto y cerrar la sesión actual. Mergealas. Agregá el feature para cambiar la imagen"

- **Account and Settings are one entry.** Both led to the same page, and there's nothing about you to change
  besides your picture: the name and email are Google's. The menu is now your name and email, *Configuración*, a
  hairline, *Cerrar sesión*. They split again only if there's more about you to manage (other sessions, leaving)
  or settings only some can change.
- **Your picture** takes the place of your initials everywhere they show (the avatar at the top right, the menu,
  settings). It's yours, not taken from Google.
  > "que sea algo así [the logo's pencil and modal] lo del cambio de imagen"

  It changes the way a company's logo does: on settings, a pencil on your avatar (on hover, always on touch
  screens) opens a modal "Tu foto" with a big preview, two choices, your initials and a picture, and "Guardar".
  Picking the picture opens the file picker, and one dropped on the modal is picked too. Saving the initials lets
  go of the picture.
- **The card stays as it is.** Two rounds of options on the settings page (`explorations/settings-alternatives`,
  ten layouts of the card, and `-2`, ten that take more sections: stacked cards, grouped rows, a side menu, tabs,
  a profile and a list, tiles, an accordion…) were set aside:
  > "Olvidate de eso. Usemos el original"

  The way the page grows is decided when there's a second section.
- **Only this session's *Cerrar sesión***: no list of other devices.
- The picture is kept as uploaded; it was first shown whole, even in a 36px circle, and is now shown through a
  lighter copy (98).

## 30. The box over a company's cards searches with AI

> "This should be a smart filter. Whatever is written there it should result on a filtering of the cards."
> "The user should send the text always, hand-typed or from mic."

Decision 17's search, built. What was weighed (2026-11-27):
- **When it runs: only when it's sent**, with Enter, typed or dictated with the field's microphone (decision 28). Nothing happens while typing: no Claude call per
  pause (the most tokens, and results that jump around), and no exact-text filter in between either, since it would
  say "Ninguna tarjeta coincide" for a question Claude would answer.
- **How: Claude reads the cards and picks.** A company has about ten cards, 5 to 11 KB of text, so one call with all
  of them (`Organization#to_assistant`, the same the assistant knows) beats an index. Picked over PostgreSQL
  full-text search (words, not meaning) and embeddings with pgvector (another provider, a gem and an extension, for
  ten cards).

How it works:
- `searches#create` (`Organization::Search`) sends the query with the company's saved cards to Claude, which answers
  in a fixed JSON shape: the cards that have what's asked, most likely first, few, none when no card does. Only the
  company's saved cards it names are shown, once each.
- The picks take the list's place, each with Claude's reason (a dozen words at most) where the card's first line
  goes. The results don't drag. Emptying the box brings the list back.
  While it searches the box is read-only, so it can't be emptied or sent again before the answer comes, and it shows
  it: the text turns grey with the AI's violet sweeping through it, the microphone steps aside and a thin bar in the
  AI's gradient runs along the field's bottom edge (a mix of 2 and 3 of 5 proposals,
  `~/general/orgnotes-search-locked-alternatives`).
- Nothing found says "En <empresa>, ninguna tarjeta coincide con “…”"; a failed call says why, with the assistant's messages.
- The model is the assistant's (`claude-opus-5-5`) at low effort: about 2 to 3 seconds; the field breathes meanwhile.
  Haiku 5.5 was measured on the same six searches: faster (1 to 2 seconds) and about 35 times cheaper, but it added
  cards that didn't have it ("luz" brought the gas bill and the alarm). > "Usá Opus entonces."
- No send arrow: the microphone sits at the field's end and Enter sends, as in the widget (decision 28).
- (Replaced by decision 35's slider.) **Haiku 5.5 in development** (`config.x.search_model`), to spend less of the API credit while trying things; Opus
  everywhere else. Only the search: the assistant stays on Opus in development too, since Haiku lacks its web
  search tool and would fill cards worse than production does.

## 31. "Usar IA": a switch in the avatar menu that stops the AI's calls, locally

Replaced by decision 35: there is no "off" any more.

> "Add a toggle here to allow/prevent real AI calls. When off bypass the calls." It's for local development only.

- **In the avatar menu, in development only** (and in tests), between Configuración and Cerrar sesión: "Usar IA"
  with a small switch at its end, in the AI's gradient when on. Production has no switch and no route for it: the
  AI is always on there.
- **A file, not the database**: off is `tmp/ai-off-development.txt` (`AiCalls`), the way `bin/rails dev:cache` turns caching on
  with `tmp/caching-dev.txt`. It's the machine's setting, for whoever uses the app there. A first version kept it
  per user in a `users` column, shown in production too; that was a misreading and was dropped before merging.
- **Off, nothing calls Claude**: the search and the assistant (widget and the card's field) answer "La IA está
  apagada. Prendela desde tu menú, arriba a la derecha." where their answer would go. Nothing is made up in its
  place: no fake cards, no fake changes to a card.

## 32. Pages slide from the general to the particular

> "I want for the home page to slide to the left and render a biz when a biz is clicked on"

> "Tratá de hacer el código cosa de que si se agregan más secciones que van de lo general a lo particular y
> viceversa, funcione así por defecto"

- **The general is to the left, the particular to the right.** Opening a company, a card, or a new card's form
  slides the page out to the left and the new one in from the right, like a phone app. Going back, by the link or
  the browser, slides the other way.
- **The assistant's widget never slides**: "El widged debería ser siempre estático".
- **A page says where it is, not where it goes.** Each one says how deep it is (the list 0, a company 1, a card or a
  new card's form 2, the form editing a card 3). Comparing the page you leave with the one you reach gives the way,
  so the browser's back and forward slide right too, and a new section only has to say its depth. A page that says nothing (settings, sign-in) changes as before, and so does
  coming back to the same page, like saving a company's details.
- **One slide a visit.** Opening a card goes through its draft: `topics#show` redirects to the draft's form, and
  Turbo follows a redirect with a second visit that draws the page again, in a view transition of its own. That
  second visit, to the same depth, slid the card in again; now it doesn't slide. A cached copy and then the fresh
  page, in one visit, still share the one slide.
- **No widget on the card form**: "El widget no debería aparecen en la página de edición de una card". The
  field under the card (decision 26) is how you ask for changes there. The widget's conversation on a draft went
  with it, and so did the flag that told it from the field's: a draft has one conversation per user, the field's.
- It's the browser's View Transitions, through Turbo. **No banner for browsers without them.** Every current one
  has them (Firefox since 144); an older one just changes page as before, and losing an animation isn't worth
  asking anyone to switch browsers.
- With reduced motion turned on, Turbo leaves the slide out.

## 33. A card's top row: back, and Editar

> "Que en el header tenga el "back" igual que ahora, […] y al lado izquierdo del usuario, un "Editar" con el
> ícono"

A direct ask, so no options round. On a card's page the top row is the way back to the company on the left, and a
pill with the pencil and "Editar" just before you on the right. The pencil in the card's corner is gone: one way to
edit, where the page's other actions are.

The arrows to the cards before and after, with "N de M" (decision 14), are gone too: "Mejor sacá esto
directamente". A card is reached from its company. Only the arrows moved between cards, so the slide between
cards (decision 32) went with them.

## 34. A slider beside the assistant's button picks the model, locally

> "Me está matando el crédito las pruebas locales. Quiero que me dejes elegir entre tres modelos. Opus, el que sigue
> en calidad y uno berreta, y que use el seleccionado en cualquier situación."

- **Opus 5.5, Sonnet 5.5 and Haiku 5.5**, the best, the next and the cheapest. Nothing is cheaper than Haiku 5.5
  ($0.10 / $0.50 per million tokens; Sonnet is 20 times that, Opus 40).
- **One pick for every call**: the cards' search, the widget and the field under a card (`AiModel`). Haiku until one
  is picked, so a fresh checkout spends little. Production has no slider and no route: always Opus.
- **A slider left of the round button**, as tall as it and centred with it: the three names over three notches and
  the knob in the AI's gradient. Click a name or drag the knob; let go, it snaps to the nearest notch and the pick is
  saved at once. "Slider", picked from 10 proposals (`~/general/model-picker-alternatives`). On every page,
  once signed in: in the bottom-right corner where there's no widget (the card form, the list of organizations).
  > "que sea vea siempre y en toda página, a pesar de que no esté el widget (siempre que sea dev environment)"
- **A file in tmp/**, like decision 31's switch was: the machine's setting, not the user's.
- **No "off"**: "eso nunca va a ser una opción". The "Usar IA" switch (decision 31) is gone with its route and its
  "La IA está apagada" message, and so is decision 30's Haiku for the search in development.
- **On Haiku a request Claude declines just stops**: Haiku has no fallback. Opus and Sonnet keep it.
- **Every model searches the web.** At first Haiku went without it, on the belief that it lacked the tool with
  dynamic filtering; it doesn't, and without it, asked for a picture of Perón, it said it couldn't search the
  internet. > "pensé que esto estaba solucionado, pero revisá"

## 35. The card saves itself, with undo and redo over its last 20 versions

> "Que se guarde automáticamente cada X cantidad de tiempo, y que haya un volver atrás hasta las últimas 20 versiones
> autoguardadas." Then: "Elimiá el botón azul. Cambiarlo por uno así [el "Editar" de la tarjeta] que diga algo cómo
> "Ver completo"", and of 11 options for undo, "Deshacer y rehacer", with the time of "Guardada 15:42".

Issue #7. The draft already saved itself as it was typed (decision 20); what didn't happen on its own was the save
into the card. Now it does:

- **Every 10 seconds** while the form is open, when the page is hidden, and before leaving by "← Company", the draft
  goes into its card. The draft stays, to go on editing. Empty lines and blocks stay out of the card but stay in the
  draft, so a part just added isn't taken away while it's being filled. The first save of a new card makes it, last
  in its company (first since decision 101). A draft with nothing in it leaves the card as it was.
- **Three dots** in place of the blue floppy disk, a white circle opening a menu like the avatar's: "Ver completo"
  (with an eye) saves one last time, the draft goes, and the card's page opens, a new card's too; "Eliminar tarjeta"
  (in red, with a bin) asks first in the modal, then the card goes with its draft and its versions. First it was a
  "Ver completo" pill like the card's "Editar" (decision 33); then: "cambiá esto por el tipico three dots vertical y
  que abra un menú contextual para "Ver completo" o "Eliminar" tarjeta. El último tiene que levantar un modal de
  confirmación".
  "Ver completo" only shows once there's a card, after a new card's first save: > "El ver completo no tiene que estar
  si no se ha guardado todavía".
- **Versions live in the database**, on the card: each save that changes it is one, the first after the card as it
  was before editing. The last 20 stay. A version holds on to the files its blocks name, so going back to a picture
  removed since brings it back.
- **Undo and redo** in one pill in the top row, before "Ver completo", with "Guardada 15:42" (or "Guardada el 3/11")
  in grey before it. Both move the card and the draft between versions. Undo first saves what isn't saved yet, so it
  can be redone; an edit not saved yet wakes undo at once. The next save after an undo drops what was undone.
- **The assistant's changes are one version.** The card is saved before an instruction and after it, so one undo
  takes away what it wrote.

This changes decision 17's "the user is the one who saves": what the assistant writes reaches the card without anyone
confirming it. Undo is what makes that safe. While a card is being edited, its page shows what was last saved.

## 36. The assistant's question floats over the card, and is answered from the field

> "Esto tampoco lo quiero [the question in the bar, with Descartar]. Para una burbuja o similar arriba del textfield
> con la pregunta. La respuesta se tiene que hacer desde el mismo textfield, así que el placeholder tiene que cambiar."

Two rounds of options on the real form (`~/general/card-question-alternatives*`):
- **Round 1** (5 options): **picked 5, "Gradient bubble"**: a bubble in the AI's gradient coming out of the badge,
  with a × to let the question go.
- **Round 2** (10 options built on it): **picked 3, "Over the card"**: it floats over the bottom of the card instead
  of pushing the field down. Then: "debería ponerse transparente al hacer hover" (to 0.3, "un poco menos
  transparente"), "y que no se ponga transparente cuando se hace hover sobre la x". Later, the same for its other
  buttons: "Para botones cómo el de subir imagen, el buble no debería hacerse transparente".

How it works:
- **Claude asks with a tool**, `ask`, never in its answer's text, so a question can't be mistaken for an answer.
  Like `request_file`, the run stops on it; what's written next in the field goes back as its result, with the
  card as it is then. The field's placeholder says "Respondele acá" while the question is up.
- **A file request is a question too**: the same bubble, with "Subir imagen" or "Subir PDF" in it. The bar under
  the field only says the steps, or what went wrong.
- **× puts the bubble away** on the page only; what's written next still answers the question, since Claude is
  waiting for an answer.

## 37. The card is locked while the assistant is on it, and its own card stays out of its instructions

> "Si no hay nada nuevo que guardar, que no mande a guardar. Si yo le mando algo a Claude, que la tarjeta no se pueda
> editar hasta que termine. Si la respuesta es una pregunta, entonces el formulario tiene que seguir bloqueado. Así
> sucesivamente hasta que Claude reaccione sin preguntar."

It came from an error: "Algo falló" on the second instruction to a card. Claude's earlier thinking is bound to the
system prompt and tools it was made with, and the system prompt held every saved card, this one too, which now
changes every time the card saves itself. The API refuses that thinking once they differ. A setting that told the
API to drop it instead was added and taken back: see the standing rule on API settings.

- **The card being edited stays out of the system prompt** on its form; it already goes, as it is then, with each
  message. Saving it no longer changes the prompt, so the thinking stays valid and the prompt cache holds. Picked
  over freezing the prompt for the whole conversation, which would hide changes to the other cards.
- **A conversation starts over when Claude's instructions change** (the prompt or a tool changed in the code, the
  day, another card), since its earlier thinking would be refused: what was said stays on record but no longer goes
  to Claude, and the card still goes with each message. Each run keeps a digest of the instructions it ran with.
  Picked over keeping the earlier messages without their thinking, which needs to know what each answer was made
  with.
- **The card saves itself only after a change by hand**: typing, a part added, removed or moved, a file. What the
  assistant writes is saved by the server, and undo and redo save themselves.
- **Locked from the moment an instruction is sent** until the assistant ends without a question (its answer, or an
  error), and once what it wrote has been typed out: the card and the parts to add can't be touched, and undo and
  redo fade. A question keeps it locked; the field stays open for the answer. × on the question unlocks it, since
  it puts the question away.
- **What was sent stays in the field**, muted and read-only, until the assistant answers (its question, an answer
  in the bubble, or done); then it goes. If it fails it stays, to send again. > "Cuando se manda el mensaje, debería
  seguir lo escrito dentro del textfield, en un tono más muted hasta que el agente responda. Por supuesto, no se
  puede editar hasta ese entonces."

## 38. The assistant's answer isn't shown, and Descartar is gone

> "No quiero que esto aparezca más, en ningún contexto" [the bar's "Le puse el título «Tarjeta de prueba» y agregué
> un párrafo de lorem ipsum." with Descartar].

What it did is on the card, typed in as it happens, and one undo in the top row takes it away (decision 35), so the
line saying what it did and Descartar went. The bar under the field only says the step it's on, or what went
wrong; when it's done it empties. Claude still ends with a few words saying what it did, which nobody sees. What
only Descartar used went with it: the instruction's copy of the card (`card_before`) and putting it back.

## 39. A form that lost its stream asks where it stands; an answer that changed nothing shows in the bubble

> "Seems this is stuck" [the field spinning and the card locked after "Agregá una imagen de Perón"].

Claude had answered in two seconds ("No puedo agregar imágenes…"), but the browser's live connection dropped right
then and came back eight seconds later; what was sent over it meanwhile is lost, so the end never arrived and the
page stayed locked. Two things, picked from options:

- **Reconnect and ask**: when the page's stream connects again while the card is locked, the page asks the server
  where the field stands (`topics/:id/instruction`) and draws it: still working, a question waiting, done (with the
  card drawn again), or what went wrong. A form opened while the assistant works or asks starts out that way too.
  Picked over making the instruction's own request wait for Claude to finish.
- **An answer that changed nothing shows in the bubble** over the card, with ×, and unlocks it; when it changed the
  card, nothing shows (decision 38). It covers what it can't do, like making a picture. Picked over always making it
  ask.

## 40. The assistant can put a picture from the web on the card

> [asked for a picture of San Martín, it added a link to Wikimedia Commons; asked again, it said it can't add
> pictures] "Cosas así van a pasar y está bien, pero cómo podemos ir mejorando el modelo?" … "Dale" [to letting it
> add the picture itself].

It had found the picture with its web search but had no way to put it on the card, so it put a link in its place.
Two changes:

- **`add_picture`**: a tool on the form that takes an address and makes a picture block, with an optional caption.
  The address can be the image's, or a page's, and then it takes the page's main picture (its `og:image`, which
  Wikipedia, Commons, even a Commons category, and most news sites have). The app downloads it (JPEG, PNG, GIF or
  WebP, up to 5 MB, three redirects) and keeps it like an upload, so the card doesn't break when the site changes.
  It only fetches from the public web, never from the app's own machine or network, since an address can come from
  a page Claude read.
- **The prompt says not to put a stand-in**: when they ask for something it can't add (a video, a document), it
  says so instead of putting something else in its place.

## 41. Thumbs for the assistant under its field, and a card to say more

> "Que sea como […] la 9 pero con thumbs up and down. Al apretarlos, que permita enviar un comentario." Then, of
> the second round: "Este […] la 2 pero que la pregunta solo esté como placeholder […] Que se agrande el height
> generosamente pero hasta cierto punto a medida que el usuario escriba."

To learn where the assistant goes wrong, from the people using it. Picked in two rounds of 10 proposals: first
*under the field* (over buttons in the bubble, which only shows when the assistant changed nothing), then
"¿Te sirvió? + tarjeta".

- **Under the field, always there**: "¿Te sirvió el asistente?" and a thumb up and a thumb down, small and grey, on
  the right. It works whether the assistant changed the card or answered in the bubble.
- **A thumb opens a white card** under it, with only a text box (its question is the placeholder: "¿Qué esperabas
  que hiciera?" for down, "¿Qué te gustó?" for up), Cancelar and Enviar. The box grows as it's typed, from two
  lines up to about ten, then scrolls. The same thumb again, Cancelar or Esc closes it.
- Enviar uses the app's primary button, as every modal does.
- **Enviar keeps it** (`Assistant::Feedback`) with a copy of everything needed to see later what happened, since
  the conversation goes on and the prompt changes: the conversation as it was, with what each call to Claude
  returned (its id, model, why it stopped, tokens and seconds, now kept on every message as `api_call`), Claude's
  instructions (model, prompt, tools), the card, and the code's revision. The form comes back empty, saying thanks.
- **A thumb down becomes a GitHub issue** of the type that fits, in the background: Claude reads the comment and
  the conversation and drafts it (Bug when the assistant did something wrong, Feature when it can't do what was
  asked, Task otherwise), with what happened and what it should have done, written to be checked on a rerun: the
  draft of a test case, to approve by hand before it becomes one. Only the comment, what was asked and that summary
  go to GitHub, never the conversation or the card. It needs a GitHub token in the credentials (`github.token`,
  with Issues write on the repo); without one, nothing is filed. A thumb up is only kept.
> "Me gusta, hace que agregue una entrada nueva a GH Issue del type que corresponda también."

## 42. A card's history, from a clock before Editar

Issue #28: the card's versions (decision 35) could only be walked from its form, one undo at a time and blind. Of
the issue's open questions, the answers picked:

- **A clock in a white circle** in the card's top row, before "Editar" (decision 33: the page's actions go there).
  It only shows when the card has more than one version: with one there's nothing to go back to.
- **"Historial" opens in the modal** (decision 5), wider than the usual one: the versions on the left, newest first,
  each with when it was saved ("Hoy 15:42", "Ayer 15:42", "3/11 15:42") and its title, the card's own marked
  "Actual"; the one picked on the right, as it was. The one before the card's own is picked at first. Nothing more
  is kept on a version to show it: who made it would need a new column, and versions from before wouldn't have it.
- **"Volver a esta versión" opens the form there**, through the card's draft (the one left open, or a new one): the
  card and the draft go to that version, the versions after it are undone and the ones before aren't, so the form's
  undo and redo go on from it, and the next save drops what's undone, as undo does. What an open draft hadn't saved
  yet is saved first, so it can be redone. Going through the draft is also the answer for a card being edited: it's
  the same draft. The card's own version can be seen but not gone back to.

## 43. The assistant on the card can be stopped: a × in the field, or Esc

> "Cuando se manda el prompt, no puede cancelar para interrumpir. Que parezca una x o que con el scape se pueda
> interrumpir y cuando pase que una bubble lo diga."

A direct ask, so no options round.

- **While it works, a × takes the microphone's place** at the end of the field, the same round button. Esc does the
  same, unless a modal is open.
- **The bubble over the card says "Interrumpiste al asistente."**, not asking, so the card and the field are free
  again at once.
- **The run ends at its next step**: before each call to Claude, after it, and before each tool. A call already on
  its way can't be taken back, so what comes after the stop is thrown away, and the run tells the page again how it
  ended, in case a step of it arrived after the stop's answer.
- **What it already wrote stays on the card**, saved as one version, so one undo takes it away. What the run added
  to the conversation no longer goes to Claude, and neither does the instruction, unless it answered a question.

## 44. A picture or a video takes the card's whole width, one per block

> "cuando se agrega una imagen o video, la misma tiene que ocupar su width o el largo total de la tarjeta. Esto del +
> no tiene que existir más. Hacé todos los cambios necesarios"

- **One file per picture or video block** (`Block.one_file`), across the card at its own proportions, on the form
  and on the saved card. One narrower than the card keeps its size, centred, never stretched. A tall one stops at
  80% of the screen's height. A picture still opens big in the modal.
- **The assistant never searches the web for a video**: asked for one, it says it can't add videos and that they
  can be uploaded from Videos. > "Que los agentes no puedan buscar video en internet, eso sí"
- **No more +**: "Imágenes" and "Videos" in the types column open the file picker, and each file picked comes in as
  a block of its own, in order. Picking nothing adds nothing, so there's no empty picture block. To change a
  picture, remove the block and add another. Documents keep their + and their list of files.
- **The import splits** a part with several pictures or videos into one block for each. Blocks saved before with
  several files show them one under the other, each across the card.

## 45. The initials move to the logo editor

> "Que las iniciales de la empresa se puedan editar desde el modal de cambio de imagen de la empresa" (issue #10)

The initials are part of how the circle looks, like its colour, so they're changed in the same modal.

- **They move, they don't double up**: the "Logo" modal gets an **Iniciales** field under the colours and the
  image, and "Datos" loses it, so its first row is the name alone. This narrows 11's "the form is exactly what the
  profile shows" to the profile's text.
- **A short field of its own**, up to 3 letters, saved with the same **Guardar** as the colour. The cover's modal
  has no initials.
- **The preview changes as they're written**, the way it does with a colour.
- **Initials written show over the logo too**, on the company's page, in the list and in the preview.

  > "Si el usuario pone iniciales, se tienen que ver a pesar de que haya una imagen"

- **The initials pick their colour**, on the same row as the field, in smaller swatches: **Automático**, then white,
  black and the four hues' own dark colours (the ones the letters already have on each colour). Automático is what
  every company had: the circle's dark colour on a colour, white with a soft shadow on a logo, so it reads on any
  picture. A colour picked is used as it is, without the shadow. Its swatch is half the dark colour, half white.

  > "Que permita elegir los colores de las iniciales, blanco y negro tienen que estar, pero dá 4 opciones más."

- **Blank initials mean no letters**, so the circle shows only its colour or its logo. The name's initials are only
  where a company starts: a new one gets them, and the companies that had blank initials got theirs saved, which is
  what their circle showed. So the field has no placeholder and no separate "hide" option.

  > "que permita u ocultar las iniciales o guardar sin iniciales"

## 46. A part is added from a + between parts, and the card takes the page's width

> "Que la tarjeta tenga full width igual que en el show" (and the types column somewhere else)

- **Picked 6, "Insert between parts", from 10 proposals** (a toolbar on the card, a dock at the bottom, chips or a
  tray of tiles at the end, a + in the top row, an icon rail in the margin, a ghost line, pills on top). The column of
  types on the left (decision 9) is gone, so the card on the form is as wide as on its own page.
- **Hovering the gap above a part shows a thin line with a round +**; after the last part it's always there, so an
  empty card has it too. Clicking it opens the types under it, three to a row, and the part picked goes in at that
  spot, focused. Pictures and videos still open the file picker (decision 44), and the files picked come in
  together, in order, at that spot.
- **The menu is drawn once** and moved to the + that opened it, so the page doesn't carry the types once per part.

## 47. Every card has a kind: General, Novedades, Decisiones, Trámites, Finanzas, Propiedades

> "Los tipos tienen que ser guardados en la BD como una tabla aparte: con id, texto y color. El texto tiene que ser
> limitado a 15 caracteres. Se tiene que seleccionar uno por tarjeta, ninguna tarjeta puede quedar sin." Then: "Que
> estos iconos tengan relación directa 1-1 con el tipo, se deberían guardar en la misma tabla."

- **A table of their own, `kinds`**: a name (15 characters at most), a colour and an icon. The icon is the name of
  one of the app's line icons (`IconsHelper`), so the drawings stay with the others and a kind just picks one. The
  same for every company. Called "kind" in the code, since "type" is already the parts' (decision 9).
- **Every card has one.** The cards there were became General, and General, the first kind, is the cards' column
  default, so a new card starts with it and none is ever without one. A card's versions keep its kind, so undo
  and redo take it back too.
- **Six kinds to start**, in `db/seeds.rb`, picked from what the WhatsApp cards are about: General (what they do,
  who to talk to, the board), Novedades, Decisiones, Trámites, Finanzas, Propiedades. Every entry in the seed
  folder names its kind (`"kind"` in its json, "Tipo:" in its readable part); one the app doesn't have stops the
  import.
- **The list: "Etiqueta junto al título", picked 8 from 10 proposals** (`explorations/card-kind-alternatives`).
  Each row's tile shows its kind's icon in its colour, in place of its first part's icon (decision 10), and its
  kind's name sits beside the title in a soft pill of its colour.
- **The form: option 1's pill, above the title.** It opens the kinds, each with its icon; the one picked is saved
  into the draft like the rest.
- **The assistant knows them**: each card it reads has its kind, so the search can find "las decisiones de este
  año", and on the form it gives a new card the kind that fits (`set_kind`).

## 48. Every checkout keeps its files in one folder in development

> "Una imagen de la tarjeta se ve rota después de guardarla" (issue #34)

- **What broke:** the development database is one for every checkout (the main one and each worktree), but each
  kept the files it uploaded in its own `storage/`. A picture added from a worktree showed broken when the app ran
  from another checkout, and was lost for good once `/merge-and-close` removed that worktree. Pictures, videos and
  documents alike, uploaded or brought by the assistant. Production has one storage volume, so it never happened
  there, and the code that shares a file between the draft, the card and its versions was fine.
- **Development keeps the files in `~/orgnotes-storage`**, or `ORGNOTES_STORAGE_DIR`, like the backups (outside the
  app, since they hold the real data). Production and the tests keep theirs as before. It's still the `local`
  service with another folder, not a service of its own: every blob keeps the name of the service it was stored
  in, and is looked for there.
- The files every checkout had were copied there. The two whose worktree was already gone came back too: the
  assistant's picture from the web it came from, and a GIF from an identical copy.

## 49. A thumb down goes to Linear, not GitHub

> "Hay una parte del sistema que reporta a github issues cuando hay un thumbs down. Que vaya a Linear, al backlog de
> https://linear.app/marianoggf/project/orgnotes-ee98d0ec7c54/overview"

- **The issue decision 41 files now goes to the backlog of orgnotes' Linear project** (team Marian, `MAR`), through
  Linear's GraphQL API. Claude still drafts it the same way; only where it lands changes. The ideas and bugs that
  were GitHub issues moved to that project too.
- **Its type is one of the team's labels**: Bug when the assistant did something wrong, Feature when it was asked
  for something it can't do, Improvement when it did what was asked but could have done it better. GitHub's Task
  had no label to go to, and Improvement says more about an assistant that got it half right.
- **The team, project, Backlog state and labels are fixed ids** in `config.x.feedback_linear`, not looked up by
  name on every thumb: one query instead of three, and a renamed label doesn't send issues astray.
- It needs a Linear API key in the credentials (`linear.api_key`); without one, nothing is filed. Linear answers
  200 with `errors` when it refuses, so a missing issue URL fails the job like an HTTP error does. The GitHub token
  (`github.token`) had no other use and was removed.

## 50. What the app reports goes to Triage

> "Update the code to use Triage"

- **A thumb down's issue lands in the MAR team's Triage, not its Backlog.** Triage is Linear's inbox for what
  comes from outside the team: each report is accepted into the Backlog, marked as a duplicate or declined there.
  Every way the app reports something later (a menu, the assistant) goes there too.
- **Mariano's own notes skip Triage** and go straight to the Backlog, so whatever sits in Triage was not written
  by him. No label is needed to tell them apart.
- **Its type is now Bug, Feature or Polish**, the workspace's Type labels; Polish replaces Improvement with the same
  meaning. **Every one also carries the Area label AI**, always, since a thumb down is only ever about the
  assistant: Claude doesn't choose it.

## 51. The app files in Linear as App Feedback, in the user's name

> "Usá a" (a Linear OAuth app), "Nombre de la persona (App Feedback)"

- **A thumb down's issue is filed by a Linear OAuth app called App Feedback**, not with Mariano's personal key, so
  Linear no longer shows him as its creator. The app asks Linear for its own token (client credentials) before
  each issue; a thumb down is rare, so keeping the token around isn't worth it.
- **It files in the name of who gave the thumb** (`createAsUser`, their Google name): Linear shows "Ana González
  (via App Feedback)". The "via" is Linear's and can't be removed.
- The credentials are `linear.client_id` and `linear.client_secret`; `linear.api_key` is gone. Without them,
  nothing is filed.

## 52. The paths to try by hand are checklists in `docs/qa/`

> "Que me recomendás para poder ir recordando caminos que probar manualmente? Por ejemplo, probar el proceso de
> mandar feedback desde el thumb up/down, desde la app hasta linear?" Then: "que claude al hacer un trabajo se fije
> de revisar si algo está desactalizado […] Pero no no agregue cada tontera que se le ocurra sino va a terminar
> siendo muy grande"

- **One Markdown checklist per flow in `docs/qa/`**: what's needed first, then numbered steps, each with what should
  be seen. In the repo, they change in the same commit as the behaviour, and an agent can read and run them. Kept
  as Linear issues or in a test management tool, they'd drift away from the code.
- **Only what the tests can't see goes in them**: the real outside service (Linear, Claude), what the browser shows.
  What a stubbed test can check stays a test. The first is `feedback-to-linear.md`.
- **An agent keeps them true**: a change that makes a step wrong fixes it in the same commit. A new step or
  checklist only for a flow the tests can't reach or a bug that got past them, never for every change, so each
  stays short enough to run.
- The pull request's Manual tests section says which checklist was run.

> "Antes de modificar nada en un MD o crear uno, Claude tiene que hacer la prueba VS Chrome. Si por alguna razón no
> puede, tiene que avisasrle al usuario cuando se corre /merge-and-close. Lo único que puede modificar MD, o crear
> uno nuevo sin probar es agregar un TODO"

- **A checklist is only written from a run in Chrome**, never from reading the code: the code says what should
  happen, the run says what does. Without a run, all an agent may add is a `TODO:` line saying what to try and what
  it would change, add or remove.
- **`/merge-and-close` warns about those TODOs before merging** and asks whether to go on, so an untried step isn't
  forgotten once the worktree is gone. It's written in the repo's `CLAUDE.md`, not in the skill, which serves other
  repos too.
- **When the branch added the TODOs, it offers to address them first**: run those flows in Chrome and fix the
  checklists, then merge. > "Update so /merge-and-close offers to address them, when added by the branch itself"

## 53. Anyone can send an idea or a problem from the footer of every page

> "Que los usuarios puedan mandar ideas y problemas desde la app" (MAR-5), "Usá … ?o=6"

- **Every page ends with a quiet line, "¿Una idea o algo que anda mal? Contanos"** ("Page footer", picked from 10
  proposals that all kept it out of the avatar menu, which decision 29 had kept small on purpose). "Contanos"
  opens the app's one modal: a title, one box with an example of an idea and of a problem as its placeholder, and
  Enviar. The window was picked from 10 proposals.
- **It's filed while the user waits**, not in a background job like a thumb down: the button says "Enviando…" and
  the modal only says "¡Gracias! Le llegó a Mariano." once the issue is in Linear. When it can't be filed (Claude
  or Linear fails, or there are no credentials), the form stays with what they wrote and says it couldn't be sent,
  and the app keeps nothing, so sending again doesn't leave a copy behind. "Le llegó" has to be true.
- **No type to pick.** Claude reads it and types it Bug, Feature or Polish, with a title, as for a thumb down. No
  Area label: it can be about anything, and choosing one is for Triage.
- **It goes to Linear's Triage, not GitHub** as the ticket first said: the backlog moved to Linear (decision 49),
  and what comes from outside the team goes to Triage (decision 50), filed by App Feedback in the sender's name
  (decision 51). The thumb down and this share one `Linear` class.
- **The issue carries what they wrote, as written, and the page they were on** (its path, not its content), so no
  one has to ask "¿dónde pasó?". The app keeps it too (`feedbacks`), with the code's revision.
- Not now: sending it through the assistant (decision 17 holds: the assistant never saves), screenshots, and
  telling the sender what came of it.

## 54. The frequent questions are reached from the avatar menu

> "Sección de preguntas frecuentes (FAQ) sobre cómo usar la app" (MAR-35), option 4, "Avatar menu"

- **"Preguntas frecuentes", with a ? icon, is the avatar menu's second item, right under "Configuración"** and in
  the same group ("Avatar menu", picked from 10 proposals: footer links, a ? or "Ayuda" by the avatar, a floating
  pill, a hint under the search). The menu is now your name and email, *Configuración*, *Preguntas frecuentes*, a
  hairline, *Cerrar sesión* (decision 29 had kept it to Configuración alone).
- It opens a page of its own, `/faq`, in the app's usual layout. What the page holds and how it looks is decided
  apart.

## 55. The frequent questions: a list in a card, one answer at a time

> "El sidebar tiene que ser tipo card, donde están todas las Q de FAQ. Cada vez que se hace click en una Q debería
> cargarse el HTML correspondiente", "Tiene que tener una entrada de bienvenida", then "?o=0", "sacale esto de
> 'tarjetas'. No va a tener subdivisión"

- **A card on the left lists every question, with "Bienvenida" first and a hairline under it; a big card on the
  right shows the one picked** ("Lista simple", picked from 3 proposals, after two rounds of 10: accordions,
  tabs, a search box, bubbles, an index on the side or on top). The list has no themes: one plain run of questions.
- **The list names each question shortly** ("Tarjetas", "Buscar", "Recuperar cambios"…; "Short names", picked from
  10 proposals) > "No me convence las preguntas. Lo siento muy ruidoso": eight questions of one or two lines each
  made a wall of text. The full question stays as its answer's title. They go from what's used first to what's
  most advanced: cards, search, drafts, undo, asking the assistant, the assistant writing for you (which asks for
  more trust), Claude, and privacy last.
- **Every answer is already in the page, hidden**; a click shows it in place of the one showing, without a request.
  The address keeps it (`/faq#search`), so a link can open one question.
- **The page opens on the welcome**, under the home page's sky at the same hour, with its greeting (decision 27).
- **The questions and answers are written in `es.yml`**, like every other text: a static page, nothing in the
  database. An answer that needs more than text has a partial in `faqs/answers`, shown between its text and the
  rest of it.
- **The first five questions**, in this order: what a card is (its kinds and every part it can hold, read from
  the app itself, with the form's icons), whether the assistant can write on a card for you, how to get back what
  was deleted or changed by mistake (undo and redo, the history, the nightly backup), how to find something in a
  company (the search), and who can see all this and whether it's safe (only the allowed accounts; what goes out
  to Claude, and that Anthropic doesn't train on it and deletes it; the app's security measures, each checked in the
  code; and, last and quieter, what goes to Linear and the browser's speech service). > "que quede claro que es para cualquier
  cosa": a card is a blank page for anything about a company.
- **The text reads like the app**: a button named in an answer is a small chip like the real one, with its icon
  (`FaqsHelper` lets es.yml show the app's icons as `%{undo}`, `%{edit}`…), keys are keys, how-tos are numbered
  steps, a tip sits on the soft blue's tint, and the security measures are a list of checks.
- **Three answers play what they say**, each with a small animation on copies of the real pieces and the real
  texts: the assistant's (the card form, its field and bar: it writes a list, then you tick a task and type another
  by hand, and the card saves itself), the undo's (a part taken away with its × and brought back with Deshacer) and
  the search's (the box and its list). Pure CSS, no controller: they loop calmly, start over when their answer
  opens, and with reduced motion stay at how they end.
- **The tone sells it a little**, without overdoing it: the assistant is "lo mejor de la app", the autosave is good
  news in a banner, and the search gets a teleshopping line ("¿No estás cansado de no acordarte la palabra
  exacta?").

## 56. A welcome on the home page: the sun brings the frequent questions

Changed by 102: the shadow stays until the sun is home, and the pointing bubble has two answers instead of its ×.
Changed by 103: the question has no ×, and its answers are "¡Dale, vamos a verlo!" and "Gracias! Pero quizá luego.";
"No se me cantan las pelotas", the tease and the "Salame" are only Mauricio's now. Changed by 104: the question's
words are new, one for everyone and one for Mauricio, who first gets a thought. Changed by 113: the way up, to the
question, takes half as long.

> "Banner de bienvenida con acceso a FAQ" (MAR-37), "En el home. Que sea bonito, sobre todo en el contexto de la
> página", then the sun: "Cómo saliendo de las montañas con gafas de sol…"

- **A speech bubble under the mountains** ("Bubble on the mountains", picked from 10 proposals: a handwritten line in
  the sky, a soft card above the list, the bubble, each with three texts), brought by **the sun as a character**. It
  starts as the usual sun and stays a moment; turns round slowly where it is, showing it had its back to you and wears
  sunglasses; rises out of the mountains growing to about twice the size; takes its time taking the glasses off; tilts
  its face (not the circle) as if sizing you up and straightens back; asks; and a few seconds later a smile forms
  slowly. It starts and ends as the hour's own sun, in its place and colour (low and orange at dusk, pale at night),
  and is the day's sun while it's up; when it's over the usual sun or moon fades back in where it is.
- **Its start can't look like a stuck app** (MAR-61: "No se nota al principio y parece que la app está rota"):
  "Overlay", picked from 10 proposals (a quicker start, a dimmed page, a glow, typing dots, an early hello, an
  unblocked page, a spotlight, rays, a hop, the greeting saying it), and itself a mix of three of them. From the
  first moment until you answer, the page (the question, your menu, the list) fades and blurs, a soft shadow covers
  everything but a light round the sun that follows it as it rises, and the sun pulses and sends out rings until
  it's up. Answering (the × or "No") lifts it as the sun starts teasing; the timing is unchanged. With reduced motion
  the page is dimmed under the light, with no pulse.
- **What it says**, in the user's words: "Esto es nuevo para vos y sé que por ahí la tecnología no es lo tuyo.
  ¿Por qué no mirás una intro primero?", with no link: your "Dale, vamos a verlo" goes to the frequent questions
  (decision 55), whose welcome is the intro video (decision 71).
- **You answer from two bubbles of your own** under its question, each coming out of your circle as in the menu,
  on the right as in a chat, their tips on the right: "Dale, vamos a verlo" goes to the frequent questions, "No se me
  cantan las pelotas" what the × does.
- **Its × doesn't end it**: "¿Sos medio cabeza de termo, ah?", then the sun goes to your avatar, slowly reaches
  out and presses it, and as the menu opens moves beside it to point at *Preguntas frecuentes* with both hands:
  "Cuando se te llene el culo de preguntas, hacé click acá en “Preguntas frecuentes”. Salame." The tease has no
  ×. For 3 seconds nothing can be done; then the only two things that can be clicked are *Preguntas frecuentes* in
  the menu and the bubble's ×, which closes the menu and sends the sun back the way it came: glasses on, back
  between the mountains while it shrinks, and it turns its back again, as the usual sun. Not the page, not the rest
  of the menu, not Esc.
- **The bubbles float over the page**, which doesn't move or make room for them. **Until the sun is back in its
  place (or you've gone to the frequent questions), nothing but the bubbles can be clicked**, apart from
  *Preguntas frecuentes* once the sun has pointed at it for 3 seconds: it's only once.
- **It's closed for good, per user, in the database** (`users.welcome_closed_at`), at the first × or at "Dale",
  not in the browser, so it doesn't come back on another device. The rest plays out in that same visit and never
  again. A change to the frequent questions doesn't bring it back.
- Closing it is `DELETE /welcome`: back home from the × without JavaScript, on to `/faq` from "Dale", and in the
  background (JSON) when the sun still has things to say. Without JavaScript it's only the first bubble.
- With reduced motion it's the end of the start at once: the sun up, facing you, no glasses, smiling, the bubble
  showing.

## 57. Orgnotes pull request descriptions follow the template

MAR-44 follows the PR 42 failure: its description had only a ticket line and omitted the chosen "Stakes & confidence"
sections.

- **The repository template is the source of truth.** Claude Code and Codex project hooks block `gh pr create` and
  body-changing `gh pr edit` calls unless the body has every required section, one selected Stakes and Confidence
  level, a bold-led change bullet, both test subsections, and no template placeholders. Screenshots stays optional.
- **A GitHub Actions check validates the description when a PR opens or its body changes.** This covers PRs created or
  edited outside the local hooks; the check fails until the body follows the template.
- **In orgnotes, feature ideas go through `/orgnotes-linear-backlog` to Mariano's `marianoggf` Linear workspace.** The
  global `feature-idea` skill keeps its GitHub behavior in other repositories and routes orgnotes to that project
  skill. No open GitHub issues remained when this was checked for MAR-44.

## 58. Claude connects to orgnotes as an MCP connector, and its cards start unpublished

> "Sign-in is Google, as the app already does it." "Add a new state, a draft. Each draft is visible only to the user
> creating it, until it's published with a button ('Publicar'). So it's saved but not public." (MAR-8, the owner's
> words, translated.) A stand-alone mock of the whole flow came first (`~/general/orgnotes-mcp/mock/server.py`).

**Connecting.** Claude (Claude Code now; claude.ai and the phone once the app is online) adds orgnotes as a custom
connector at `<app>/mcp`.
- **The sign-in is the app's own**: the consent page sits behind the same session as every page, so without one it
  goes through Google's (or the developer one, locally) with the same allow list, and comes back. No email rule of
  its own. Then a short page, "Conectar Claude con orgnotes": who you are, what Claude will be able to do, Cancelar
  and Permitir inline. A small direct ask, so no options round; it's a sibling of the sign-in card.
- **An OAuth 2.1 server written out, no gem** (the plan's few-gems rule): the protected resource and authorization
  server metadata, dynamic client registration, the consent page with PKCE S256 only, and the token endpoint for codes
  and refresh tokens (`OAuth::Client`, `OAuth::Code`, `OAuth::Token`, `OAuth::Authorization`). Doorkeeper would do the
  same with a gem and its own tables and screens. Secrets, codes and tokens are kept as SHA-256 digests. A code lasts
  five minutes and works once; an access token lasts an hour; a refresh token lasts 90 days and works once, so it
  rotates. A token stops working when its user leaves the allow list. Redirect addresses are https, or http to this
  machine (Claude Code listens there while you sign in).
- **The MCP endpoint is stateless JSON-RPC over POST** (Streamable HTTP answered as `application/json`): no session id
  and no event stream, so GET and DELETE answer 405. Without a good token it's a 401 whose `WWW-Authenticate` points
  at the resource metadata, which is how Claude finds the rest. A browser `Origin` other than the app's is turned
  away. The registration, token and MCP endpoints are API controllers, with no cookies and so no CSRF token; the
  consent page keeps both. Every address comes from the request, so it works once online as is (behind a TLS proxy,
  with `config.assume_ssl`).

**The tools**, in `app/models/mcp/tools/`: `list_organizations`, `read_organization`, `search_cards`, `read_card`,
`create_card` and `edit_card`. Reading comes first because Claude has to find the card to change and check a card
against the others. Block content is the in-app assistant's schema (`Assistant::Tools::CONTENT`), for the same eight
types; pictures, videos and documents are only read. A tool's mistake comes back as an `isError` result saying what
to fix, never as a protocol error.
- `search_cards` matches words, accents and case aside, in one company or all, best first. Not Claude, as the
  in-app search (30) is: the caller is already Claude, and it can read what it finds.
- `edit_card` takes a title, a kind and a list of changes to the blocks (add, replace, remove, move), applied all
  or none. **Each call is one version of the card** (`Topic#revise`, `save_card`'s rules), so it can be undone from
  the card's history or its form, published or not. A draft left open on the card is brought to it, so its next save
  doesn't take the card back; a form open at that very moment would lose track of its blocks, which is rare enough
  for a family.
- **How Claude behaves** is in the server's `instructions` and the tools' descriptions, in English, telling it to
  talk Spanish: ask what's really unclear before and during the work, and no more; end with short follow-up
  questions; remind that the card is unpublished, with its link; once the user says it's done, offer suggestions,
  recommending a strong model for that step (Claude Opus 5.5 at high effort or above), and give them as a numbered
  list after reviewing the card and the company's other cards for conflicts and repeats.

**Unpublished cards.**
- **Named `published` (a boolean) and `creator`** on topics, not `draft` and `publish`, which already are the form's
  working copy and "Ver completo" (20, 35). `Topic#make_public` is "Publicar". The column defaults to true, so every
  card there was, every card the app makes and anything an older checkout writes to the shared development database
  is published; a nullable `published_at` would have left those hidden from everyone.
- **Only the connector's cards start unpublished; the app's own cards stay as decision 35 has them**, published as
  they're saved. That's the agent's call, not the owner's: widening it is setting `published: false` and the creator
  where the app makes a card. Cards made in the app have no creator, for now.
- **Only its creator sees an unpublished card**: in the company's list, with a quiet grey "Borrador" after its kind;
  in the search; in the in-app assistant's context, marked `unpublished`; and its page, where "Publicar", in the
  page's soft blue, sits in the top row after "Editar", and "· Borrador" follows "Actualizada". Anyone else gets a
  404, for the card and for a copy of it to edit. Publicar isn't an edit, so "Actualizada" stays; the page flashes.
- **Someone leaving takes their unpublished cards along**, since nobody else could ever see them; their published
  cards stay, without a creator.

## 59. The assistant on the frequent questions answers from them alone

> "Borrá lo del '¿No está lo que buscás? Preguntale al asistente…' porque todavía no tenemos un widget para el FAQ.
> Agregarlo a esa página." (MAR-48, the owner's words.)

- **The same widget as on every other page**, with no organization: its conversation has none (`organization_id`
  may now be empty), so it isn't tied to a company and streams to the user's `:faq` channel. Not a widget of its own.
- **It knows only the questions and their answers**, read from `faqs.show.questions` into its prompt as plain text.
  What the app does or promises comes from there, so it can't promise what the page doesn't. No tools and no web
  search: there's nothing else for it to read, and the web would bring promises that aren't the app's.
- **It points to a question as `[[key]]`**, and the bubble turns that into a link that opens the question on the
  page. A key that isn't a question stays as written.
- **What the app doesn't do goes to "Contanos"**, at the foot of the page (decision 53): the assistant says so; it
  doesn't send anything itself.
- **The welcome invites to ask it again**, in its `.faq-note`.

## 60. The widget offers the card to update, or a new one, for what the cards don't have

> "Que el widget, cuando le contás algo que las tarjetas no tienen, ofrezca el link a la tarjeta para actualizarla o
> sugiera crear una nueva." (MAR-45, the owner's words.)

- **It still only reads: it proposes, never writes.** A tool of its own, `offer_card` (`Assistant::Tools::WIDGET`,
  not on the card form), takes a card's `topic_id`, or none for a new card, and the instruction for that card's
  assistant. Running it changes nothing; it checks the card is one of the organization's that the user can see.
- **A button under the answer, like the upload button.** The bubble shows "Actualizar «título»" for each card
  offered and "Crear tarjeta" for a new one, at most three, one per card, read back from the run's `offer_card`
  calls (`Assistant::Message#offers`). They are the pencil and "+ Agregar tarjeta" (`topics#create`), so the draft
  is made the way it always is. Same look as the upload button: no options round, since it's a sibling of it.
- **What you told it goes along, but isn't sent.** The button carries the instruction; `topics#create` puts it in
  the flash (cut at 1,000 characters, since the flash lives in the session's cookie) and the form opens with it in
  the field, focused. You read it and send it with Enter, or change it: the assistant on the form never acts on
  something you haven't sent. The flash means a reload doesn't bring it back.
- **Only when it's clear you're telling it something** the cards don't have or contradict: never for a plain
  question, nor for what the cards already say. That's in its prompt, not in code.

## 61. The widget's empty conversation says which assistant it is

The three assistants in the widget (the company's, the card's and the frequent questions') looked the same: only the
field's placeholder told them apart. "Presentación al centro", picked from 10 proposals (a local options page on a
copy of the real widget, with the company, card and FAQ assistants side by side), over a subtitle in the header, an
intro bubble, suggested questions, a named header, a "puedo / no puedo" box, a pill with a tooltip, a teaser by the
closed button and a line under the field.

- **In the middle of the empty conversation: an avatar, a question and one line** (`assistant/_intro`). The company's
  shows its initials and how many cards it reads, the ones the user sees (the same ones in its prompt); the card's, a
  card and the card it starts from; the frequent questions', a question mark. In the AI's gradient (decision 23).
- **Only while the conversation is empty.** It goes as soon as a message is sent (`.ai.working`) and stays away once
  the thread has a bubble, in CSS alone: each visit starts a new conversation, so it's back on the next page.
- **What each one says comes from what it can do** (`Assistant::Prompt`), nothing it doesn't: the company's reads its
  cards and searches the web, the card's starts with the card and goes on to the others when needed, the frequent
  questions' knows them and how the app is used.
- **The panel is above your avatar menu.** On a short window the open panel reaches the top of the page, and the
  avatar (`.me`, z-index 60) showed over its header. The widget is at 61: pressing the avatar closes the panel
  first, so its menu never opens under it.

## 62. Anyone can download a company's entries as a CSV, one row per entry

- **Why:** the information belongs to the whole family, and anyone can take it out of the app whenever they want
  (MAR-50). The point is data other tools can read, not a pretty backup: the nightly backup is for restoring the app.
- **One `.csv` with every company**, from "Descargar todo" in the avatar menu, after a modal that says what it
  holds. UTF-8 with a BOM so Excel shows accents. It opens in Excel, Sheets and Numbers with no new gem (the `csv`
  gem no longer ships with Ruby, so the few lines of quoting are written by hand in `Organization::Export`).
- **The cards each user sees**: saved ones, published or their own unpublished ones, like the company page.
- **One row per entry**, whatever its sections are. Columns, in this order: company, kind, title, content, created,
  updated, created by. The company goes first.
- **Content is the entry's sections in order, as plain text**, one after another in the same cell: text as is,
  lists and todos as bullets (`☐`/`☑`), a person as "name, phone, email", events with their date, links as their URL,
  numbers and places as they read.
- **Pictures, videos and documents stay out** of the CSV. Since decision 91 they can come with it, in a zip.
- **The CSV follows the database.** A change to companies, entries, kinds or sections (a new section type, a renamed
  or new field in a section's content) updates the CSV in the same branch, so nothing gets lost from the download
  or comes out wrong. A test fails when a block type is neither turned into text nor left out on purpose.

## 63. The assistant proposes improvements to a card, beside it, offered under every card

> "Que el asistente proponga una mejora de una tarjeta, con el antes y después, y se le puedan pedir cambios"
> (MAR-13), "?o=1 sin dudas", "Vamos con la nueve"

- **Side by side** (picked from 10 proposals, `~/general/card-proposal-alternatives`): the card as it is on the
  left, a little faded, and the proposal on the right with a lilac edge, what it changes tinted in the AI's palest
  lilac. Under the proposal, the assistant's field ("Pedile cambios a la propuesta"), then Descartar, Aceptar and
  Aceptar y editar, the last two one button group in the same colour, the second also opening the card's form
  ("Que los botones sean Descartar, Aceptar y Aceptar e ir al menú de editar"). On a phone, one under the other.
- **"Ver los cambios"**, plain clickable text at the end of the proposal's label, lists them in the modal: the
  title, then each part changed, new or taken off, each with its "Antes" (faded) and "Después" (on lilac). They
  come from comparing the proposal with the card: a part the card doesn't have is a change to a part of the same
  type the proposal dropped, or else a new one.
- **It's offered under every card** (from "Al terminar de editar", picked from 10 proposals,
  `~/general/card-proposal-entry-alternatives`, then: "Tiene que mostrarse siempre en el show, no solo con el Ver
  completo"): a quiet note between the card and the page's footer, as wide as the card, asks "¿Querés que el asistente proponga mejoras generales?" and lists what it may do. It never says something is
  wrong with the card ("un título que diga de qué se trata" was taken out: it reads as an insult to whoever wrote
  it). On a card taller than the window it floats at the window's foot ("si la tarjeta es muy grande que quede al
  pie del viewport"), and rests under the card once its end scrolls into view. × hides it until the page is opened
  again. A card with nothing in it has none. While a proposal waits, the
  note leads back to it instead.
- **A proposal is a draft copy of the card** (`proposal` on topics), written by the assistant with the same tools
  as the form. Unlike the form's draft it never saves itself into the card (decision 35): nothing reaches the card
  until Aceptar, which saves it as one version, to undo from the card's history. Descartar throws it away. Neither
  works while the assistant is still writing; × or Esc stops it, as on the form (decision 43).
- **What it proposes**: the wording, in the author's voice; the title and the kind; the order of the parts and what
  repeats; facts loose in a paragraph as their own part (a list, dates, tasks); and what it knows of the
  organization from its other cards. It keeps every fact and changes little when the card is good. It searches the
  web only when asked, and can't take the card's pictures, videos or documents off.
- Not now: the assistant offering it on its own on cards that could be better, proposing one part only, and the
  model's effort, which stays `low` like the rest of the assistant.

## 64. A floppy disk saves the card now, and "Ver completo" says it saves

> "Agregá un icono blanco con un disquete para guardar, como complemento al autoguardado. Cambiá "Ver completo" por
> "Guardar y ver completo" (y que cumpla lo que dice)", "Que el icono aunque sea tenga un loader … cuando se haga el
> autosave, que aparezca un cartel de "Guardado automáticamente" … Para el botón lo mismo pero "Guardado"

- **A white circle with a floppy disk**, after undo and redo in the form's top row, saves the draft into the card
  right away, the same save the form makes by itself every 10 seconds (decision 35), so "Guardada 14:00" updates.
  The card still saves itself: the button is for whoever wants to be sure. While it saves, the disk turns into a
  spinner. The FAQ no longer says there's no save button.
- **The disk went away** (MAR-7's branch): the form saves itself, so the top row has no button to save (nor Claude's view of the card), and the
  FAQ no longer mentions one. > "Quitá este botón"
- **The note is "Guardado", in the time's place**: it no longer says "automáticamente", and for its seconds it takes
  the place of "Guardada 18:35 · Borrador", which fades out and comes back as it goes. > "Que el guardado
  automáticamente sea solo guardado y que reemplace al [la hora] por el tiempo que existe el mensaje y luego vuelva,
  sutilmente"
- **Each save says so**: right after one, a note by "Guardada 14:00" says "Guardado automáticamente" (the autosave)
  or "Guardado" (the disk), in the page's blue with a check, and fades within three seconds. It floats beside the
  time, so nothing moves when it goes.
- **"Ver completo" is now "Guardar y ver completo"**, which is what it did: it waits for what's still being typed,
  saves the draft into the card one last time, and opens the card.

## 65. A new card starts unpublished, the app's too, until its creator presses "Publicar"

> "Que al crear una tarjeta, arranque en modo 'sin publicar', así nadie la puede ver hasta que esté terminada."

MAR-47. A new card used to be everyone's from its first save, ten seconds in (35), while it was still being written.
Of the options for its open questions, the owner picked these:

- **Decision 58's "Publicar" makes it public**, on the card's page after "Editar", as for the connector's cards.
  "Guardar y ver completo" (64) stays what it is: the last save, then the card's page.
- **"Publicar" in the form too, with a "?"**: > "Pero el usuario no tiene forma de darse cuenta!" Nothing in the form
  said the card was a borrador. Of 10 proposals on the real form, "Publicar pill": the page's soft-blue "Publicar" in
  the form's top row, before the three dots, once the first save has made the card, > "con un icono de una pregunta
  al lado para que aparezca un tooltip que explique que significa la situación". The "?" on its own read as unrelated
  to Publicar (> "No se relaciona con el publicar ese (?)"), so of 10 more proposals, "Split, ? right": one soft-blue
  pill, "Publicar | ?". And from the first round, the grey word after the saved time: "Guardada 16:24 · Borrador".
  The tooltip shows on hover, and on focus, which a tap gives. Pressing Publicar saves the draft one last time, as
  "Guardar y ver completo" does, publishes the card and opens its page.
- **The "?" went away** (MAR-7's branch): what a borrador is shows in a tooltip over "Publicar" itself, the same
  words, and the pill is "Publicar" alone. > "Quitá el signo de pregunta y usá un tooltip con el mismo mensaje"
- **On a phone the form's top row takes two lines**: with the disk (64) and "Publicar | ?" it no longer fit in one, and
  the buttons ran off the screen. Back, Publicar, the menu and the avatar stay in the first; the time, undo and redo
  and the disk go under them on the right.
- **A toast says it's published**: > "Mostrá un toaster cuando se haya públicado". On the card's page, from either
  Publicar: a pill centred at the foot, clear of the assistant's corner, "✓ Publicada. Ahora la ven todos.". Green
  (> "Puede ser verde?"): soft green with dark green text and a white check in a green circle, the app's first green.
  It rises, stays about four seconds and goes on its own, with CSS alone, and it's a `role="status"` for screen
  readers. The app's first toast, so there was none to copy; a direct ask, so no options round.
- **The FAQ has its own question for it**, "¿Quién ve una tarjeta mientras la escribo?", after "¿Qué es una
  tarjeta?": who sees a borrador, where it says so, how to publish it, that the connector's start the same way, and
  that it's only new cards.
- **Only new cards.** Editing a published card still saves into it every 10 seconds, seen at once (35). Keeping the
  old version up until an edit is finished would need a second copy of the card beside its versions.
- **Nothing else changes while it's unpublished**: it saves itself with versions to undo and redo, its creator sees it
  in the list with the grey "Borrador", in the search and in the assistant, and one left behind stays until deleted.

How: a new card's draft is made `published: false` with its creator (`Organization#new_draft(user)`), and its first
save makes the card the same way (`Topic#save_card`). Everything else is decision 58's. A new draft goes by itself
for who may see it, so someone else's isn't there for anyone else either, and an untouched one is reused only by its
own creator. This widens 58's "only the connector's cards start unpublished".

## 66. The Andes at the foot of every page, with a condor

For the app to feel friendlier, with details in the background that never compete with the content (MAR-53).
"Cordillera al pie", picked from 10 proposals (a local options page on a copy of the home page: clouds, a condor in
the header's sky, a glowing sun, a kite, a breathing gradient, the companies' colours floating, grass in the wind,
dandelion seeds and cloud shadows). The condor was asked for on top of it, flying over these mountains rather than
the header's, "porque todo esto va a ser para todas las páginas".

- **Two pale ranges fixed at the foot of every page** (`shared/_landscape`, in the layout, the sign-in page
  included), behind everything: the page's boxes and text go over them. In the hour's colours, the same three as
  the home page's sky (decision 27).
- **Mist drifts between the two ranges**, slowly (70 and 95 seconds across).
- **A condor circles up a thermal: "Térmica"**, picked from 10 proposals of how it flies (a three-quarter glide,
  bouts of wingbeats, right to left, close and big, along the ridge, a pair, a climb, there and back). A first one,
  seen from the front and crossing in a straight line, was "una especie de cosa mágica": it has to fly, with a
  direction, and move its wings. So it's a small 3D model (body, tail, the white ruff, a bare head, broad wings with
  six fingers and the pale band) seen in three quarters, projected into CSS keyframes by `script/condor.py`
  (`condor.css`). It glides in, circles twice climbing, banked into the turn and bigger as it comes closer, and
  leaves with two wingbeats, in 44 seconds.
- **Now and then, not on a loop:** once every 3 to 7 minutes, at random (the landscape controller). In development
  the first flight comes 5 seconds after a page loads, to see it without waiting.
- **It flies away from the pointer**, "como si no quisiera que lo toquen", but calmly: while the pointer is near it
  keeps veering off, with some inertia and a little tilt, at most 70 px a second and 150 px off its path, and drifts
  back once it's gone. The first version, a quick push, was "waaay" too much; a small nudge didn't "try to escape".
- **It beats its wings while it flees**, one quick deep beat a second, "para que dé más la impresión de que se quiere
  escapar". The same flight is projected a second time with the wings beating the whole way, only the wings, and
  while it flees those show over the gliding ones. It goes back to gliding at mid-beat, when the two are closest, in
  one frame: a cross-fade there showed the two wings blended. Ten moments a beat instead of fourteen keep condor.css
  at about 460 KB (93 KB compressed).
- **It doesn't start over on each page.** The drawing is `data-turbo-permanent`, but the browser starts the
  animations of an element again when Turbo moves it, so the landscape controller keeps a clock on the element and
  puts every animation back where it was on each page. Its hour is the one of the last full page load.
- **While a page slides to another, only the content slides** (`main` and the footer, decision 32), a window's width,
  and the landscape stays still behind it. Sliding the whole window, as before, either covered the company being
  opened with the landscape (when the landscape had its own layer) or turned the sky white for the slide (the
  window's picture is opaque). Checked in a slowed-down slide in headless Chrome, at night and by day. While it
  slides, what overflows the content is cut 16px out (`:active-view-transition`): otherwise the content's picture
  sat 2px off and the page jumped when the slide ended, seen in a recording and then in Chrome itself. The leaving
  page's picture keeps its slide's last frame (`animation-fill-mode: forwards`): without it, for an instant at the
  end, it went back into place and the page that was left showed behind the new one.
- **"Reducir movimiento" stops it all**, as everything else that moves.
- **A sky at the top of every page: "Cielo arriba"**, picked from 10 proposals of colour in the background
  (washes, the companies' pastels floating, a wandering light, haze over the mountains, a diagonal veil, a glow
  behind the list, poplar fluff, poplar and vine leaves falling). A tint that fades out halfway down the page and is
  always moving between two colours, a minute each way. It lives in the same permanent drawing as the mountains, so
  it doesn't start over on each page.
- **The sky follows the sun in Mendoza** (`Sky`, with sunrise and sunset worked out from the NOAA's solar equations,
  no gem). Dawn, from an hour before sunrise to an hour after, and dusk, the same around sunset: between a rosy red
  and a faint orange. Day: a sky blue that leans to white. Night: a deep night blue, from #334c94 to #4d5ba8 (picked
  with a slider on the options page), with 64 stars that twinkle, a few of them flashing a cross of light. The
  mountains keep their three hours (`part_of_day`).
- **Now and then a shooting star at night**, every 8 to 25 seconds: a streak that crosses the top of the sky in a
  second, at one steady speed (the first one sped up and slowed down, which looked odd); only its light comes and
  goes.
- **The home page's greeting is light like the moon over the night sky**, which hid the dark one. It follows the sky
  (`:has(.landscape[data-sky=night])`), not its own hour.
- **The home page's moon is now cut with a mask** instead of a circle painted in the page's colour, which showed
  as a pale disc over the pink sky.

## 67. The home page has no search box

MAR-54. The round box under "¿Qué empresa vamos a ver?" narrowed the companies by name, industry or city as you
typed. Of 10 proposals on the real home page (`~/general/home-search-alternatives`: a magnifier that opens it, the
box inside the list, the question as the box, industry chips, type anywhere, a pill in the corner, a box that also
finds cards, the AI's field above or under the list), **picked 1, "No search"**: with four companies the list is the
search, and finding something inside a company is that company's AI search (decision 30).

- The box, its Stimulus `filter` controller, its "nothing matches" line and their strings are gone.
- Without the box the header got shorter and the mountains of the sky (decision 27) ran over the top of the list,
  so the list moved up to where the box was, 20px under the question, and goes over the foot of the mountains as
  the box did: > "Subí un poco la tarjeta, aunque en algún grado la base de la montaña queden atrás de la tarjeta".
- The mountains moved 14px in from the right, the least that keeps their slope from showing past the list's round
  top-right corner.
- Later the app's name over the question (decision 84) made the header taller, the list moved down and a strip of sky
  showed between the mountains and the list; the owner asked for them joined. The mountains now hang
  from the header's foot and end on the list's top edge, whatever the header holds, and run to its right edge, at
  every hour of the day.

## 68. The greeting keeps the sky's clock

> "Porque dice buenas noches y tiene los colores de la tarde?"

The home page's greeting and header (27) turned on fixed hours, night from 8 pm, while the sky behind every page (66)
follows the sun in Mendoza, dusk lasting an hour past sunset. In late November that is until about 9:30 pm, so for an
hour and a half the page said "¡Buenas noches!" with a moon under a sunset sky.

- One clock: `Sky#time_of_day`, which `part_of_day` returns. "Night" is the sky's night, from an hour after sunset to
  an hour before sunrise; dawn is already "day" ("¡Buen día!").
- **"¡Buenas tardes!" still from 1 pm**, as in 27, though the sky stays day-blue until dusk: by the sun alone the
  greeting would say "¡Buen día!" at 3 pm. The owner left that to my call.
- The Andes at the foot of every page take their colours from the same `part_of_day`, so they turn with it.

## 69. A secret for Mauricio: he can shoot the condor down

MAR-55, an easter egg: > "si el usuario es Mauricio, al acercar el mouse al cóndor, se transforme en una mira [...]
y dispararle al cóndor. Este tiene que caer y un toaster tiene que decirle que se va a ir al infierno."

- **Only for him** (`ApplicationHelper::CONDOR_HUNTER`), and nothing in the backend: his pages' `<body>` carries what
  the toast may say (`data-condor-shots`); nobody else's page has it. On the body, not the landscape, because the body
  comes anew with every page while the landscape is permanent and would keep the last user's.
- **Only with a mouse**, not on a phone, and never with "reducir movimiento" (the condor doesn't fly then).
- **Within 200 px of the flying condor the pointer is a red sight**, and a click fires a flash. Over links, buttons and
  fields the click does what it always did, and they keep their own pointer.
- **It flees him faster**, so it's harder: 230 px a second instead of 70, up to 320 px off its path, with less inertia.
- **A hit stops it where it was** and it falls spinning behind the mountains, in a shower of grey and pale feathers.
  No sound. If he changes page while it falls, it doesn't come back mid-fall: it's gone until the next flight, which
  comes every 3 to 7 minutes as always.
- **A dark red toast sends him to hell**, one of three sentences at random, the owner's own: "Te vas a ir al
  infierno, forro.", "Sos muy mala leche" and "Alejate de mis hijos, enfermo". Eleven gentler proposals were turned
  down.
- **A secret:** not in the FAQ, nor in `docs/qa/`.

Changed by 109: no sight over the list or the menu, and on the home page the sun says "¡Pero qué pedazo de hijo de
puta!" instead of the toast.

## 70. The session closes itself after 20 minutes without use, with a warning a minute before

Changed by 77: the 20 minutes now lock the session and ask for the PIN, with no warning before.

> "Agregar timer de deslogueo cada 20m"

Until now a session never expired: only *Cerrar sesión* ended it.

- **20 minutes without use, not 20 minutes from signing in.** Every signed-in request counts as use: opening a page,
  and each save as you type (the card's background save only sends when something was changed by hand). Asking how
  long is left doesn't count. Use is `Session#last_active_at`, checked and stamped on every request; a session past
  it is destroyed, and the sign-in page says it closed after 20 minutes without use. After signing in again you're
  back on the page you were on.
- **A warning a minute before** ("¿Seguís por acá?", the app's one modal). Seguir conectado, or closing the modal any
  other way, counts as use. With a minute to go the page asks the server how much is left first, so a save in the
  background, or another tab, keeps it from warning for nothing. When the time is up the page opens itself again
  and lands on the sign-in. A computer that slept checks as soon as the page is seen again.
- Nothing typed is lost: what's typed is saved within half a second, and saving is use, so a session can only close
  20 minutes after the last thing was saved.
- **Same for everyone**, no "remember me".
- **Only the browser session.** The Claude connector's tokens (58) keep their own lifetimes. Live updates (Action
  Cable) refuse an expired session too.

## 71. The welcome of the frequent questions has a video, made of the app's own HTML and CSS and a recorded voice

MAR-49. A video that says what the app is and then how to use it, on the welcome of the frequent questions (55).
What decided its shape: > "esto es un MVP y el video puede cambiar con cada PR. Quiero algo que no sea muy costoso de
cambiar." A video file would be recorded again with every change to a screen. Tried first as a 15-second sample on
a made-up subject, with two voices, before building it.

- **It isn't a video file.** Its picture is HTML and CSS on a stage, and the audio is the clock: every CSS animation
  on the stage stands still, and the `intro-video` controller puts each at the audio's second. Playing, pausing and
  jumping along the bar need nothing else.
- **A scene is a question's own demo** (55), by its key: the scenes `assistant` and `recover` render
  `faqs/answers/_<key>`, and `cards` the demo of adding a card, now its own partial (`faqs/_demo_adding`). So a pull
  request that changes a demo changes the video with it. Five scenes are the video's own (`faqs/intro_video`):
  the home page, first and last, editing a card, the security measures, and the list of questions.
- **No card is put in order any more.** One was dragged above another as the voice said the cards can be ordered;
  his next script took the sentence out, and the move went with it.
- **A scene on security, before the list of questions** (> "que aparezcan tarjetas con las medidas de seguridad
  … superponiéndose unas a otras, desordenadas, como para que parezca que son muchas"). It opens with his
  sentences, mended where they were typed in a hurry. The measures are the ones of the question about who sees
  all this, read from the locale, so a measure added there is in the pile; each lands and leans by its place in
  the list. Before the pile there were seven seconds of an empty picture (> "en vez de tanto tiempo de vacío,
  que aparezca un candado o algo"): a padlock shows there, open, shuts at "preocuparte" and stays behind the
  pile, faint.
- **It ends on the owner, who turns out to be the narrator** (> "Es la misma persona, pero en vez de usar
  burbujas, que use la voz del narrador. Revelando que Mariano siempre fue el narrador"): he stands whole in his
  living room, his mouth moves while the voice speaks, a stretch for each run of words
  (`IntroVideo::Scene#phrases`), and the picture closes in on his face as he goes. It ended back on the home page
  before (> "Agregá una sesión de cierre que no sea cringe"), with a line written for him, over which he wrote his
  own.
- **The company's page has seven cards in the video** (> "que esta tenga más tarjetas. Aunque no sean de ninguna
  empresa de las 4, sino ejemplos de cosas clásicas de empresas"): made up, in `faqs.show.video.cards`. The
  answer about cards keeps its two.
- **Cards pile up as the voice says how many there will be** (> "agregá una animación que empiece a agregar
  tarjetas a lo loco"): the search's scene opens on it. Seventy more cards grow into the end of the list, each
  sooner after the one before, until they can't be read (> "que se acelere la velocidad en la que se van agregando
  tarjetas hasta el punto que casi ni se pueda leer"), and the page scrolls down after them in a window. Before
  "por suerte" it comes back up to the search's box in half a second. The scroll was blurred, as a fast one is on
  video, until he asked for it plain (> "Sacá el efecto blur"). Moves of the video's own, in the scene's time.
- **The search is asked aloud too** (> "mostrá de manera clara la interacción con el micrófono, cómo se ve lo que
  uno le dice en tiempo real"): after the demo's typed search, the microphone is pressed as the voice says so, the
  field looks as the app's does while it listens (the wave, the microphone lit as a stop), and each word the voice
  says is written in it when it is said, read from the recording's own times (`IntroVideo::Scene#said`). The bar
  works, and two cards are found. What is said and the two cards are the owner's, a joke on one of the family:
  made up, and in the locale under his name (`faqs.show.video.search.heard`).
- **A scene never cuts to the next** (> "que haya un suave fade-out fade-in. Que no sea muy largo, pero ahora
  es muy brusco el cambio"): one that doesn't slide away fades out as it ends, and the next fades in. The slides
  between pages of the app stay. The fades were 0.3 seconds each, and then 0.6 (> "que el tiempo de fade-out y
  fade-in sea más largo, como un respiro entre secciones"). The voice left no room for that: it stopped for as
  little as 0.08 seconds between two scenes. So the recording puts 1.2 seconds of silence in the voice where
  a scene fades into the next (`IntroVideo::BREATH`), the two fades one after the other, and the scene that
  fades in starts halfway through them. A scene may also wait before its voice or stay after it, with silence put
  in the same way.
- **The scene on security ends on the page's own list of questions** (> "se muestre el sidebar del FAQ y haga
  zoom, baje al final, ponga un highlight en el botón … y simule un click"): the pile dims, the list shows over
  it as the sidebar has it, small and whole, and grows from its foot so its end is left in the picture; the
  question about security lights under the pointer and gives when pressed. Nothing opens: the scene fades there.
- **Nothing with markup goes through a translation** in the video's partials. "Actualizada hace 3 días" over
  "Actualizada hoy" was built by giving two `<span>`s to a translation that isn't HTML, and showed as text for a
  whole take: the only look at that page had been with the history's modal over it. A test now fails when
  anything on the stage is escaped markup.
- **Adding a card ends on Publicar** (> "Cuando dice que nadie la va a ver hasta que ponés publicar: agregá el
  botón de publicar al video y la interacción"). The demo's form has the draft's row over it once the title is
  typed, as the app's has after its first save: "Guardada 16:24 · Borrador" and the "Publicar | ?" pill (65).
  "Guardada" lights at "se guarda sola", Publicar is pressed as the voice says it, and the card's page takes the
  form's place with the toast "Publicada. Ahora la ven todos.", as the app does. The demo is the question's, so
  its answer plays the same, with a fourth step lit and a fourth line in its list of steps.
- **How a card looks doesn't matter, what's in it does** (> "Hacé que el video de intro deje en claro que no
  importa que las tarjetas sean grandes, chicas o con info repetida. Lo importante es que la info esté.", MAR-116):
  a sentence at the end of the cards' scene, after Publicar, while the demo stands on the published card, and the
  same in the answer about cards. Voice only, and the assistant isn't named as the one who tidies up after: its
  proposals are off for everyone (decision 125).
- **Editing and the history have a scene of their own, after the assistant's** (> "que vaya después de esta
  sección, ya que esa sección también es de crear"). The sentences were the end of the cards' scene. Its picture
  is the video's own (`faqs/intro_video/_edit`), a loop that follows the voice as the demos do: on the page of the
  card the second scene added, Editar is pressed and the form slides in; the text is picked and written again
  and the form says it saved; back on the card, the clock is pressed and the history opens on the version
  before, with the text as it was. Its words are the cards demo's and `faqs.show.video.edit`. No question has
  a demo of the history, so none was made for one.
- **Undo comes after editing, and says nothing that scene said** (> "Esto debería ir después de lo de editar,
  pero sin repetir cosas que ya se hayan dicho en esa sección"): it lost "y cada tarjeta guarda su historial",
  and its title, "Nada se pierde", which the scene before now ends on, became "Deshacer".
- **A demo follows the voice** (> "esta vista se pasa muy rápido. Que demore un poco más antes de pasar a Agregar
  tarjeta"; > "que no se sienta acelerado"). It was stretched evenly over its scene, so what it did had nothing
  to do with what was being said, and the company's cards showed for a second and a half. Now each scene says at
  which word its demo is how far into its loop (`IntroVideo::CUES`, in the percents the demo's keyframes count
  in), and the controller plays the loop evenly between two of them and holds it where two say the same. The
  company's cards wait sixteen seconds, while the voice says what a card is, and "+ Agregar tarjeta" is pressed as
  the voice says it; the title is typed at "un título", the question as it is spoken, the thanks show at "le
  llega". A demo whose keyframes change needs its percents there changed with them; a test checks they go forward.
- **The search and the widget ask what the voice asks.** Their scenes render the same demos with other words
  (`faqs.show.video.search` and `.widget`): the question about Catastro, the cards it finds, and the question
  about the security of a property with its answer. All of it is made up and can be rewritten in the locale
  without recording again. The widget's demo sits over a company's list of cards, in the corner where the round
  button is in the app.
- **The scene before the last is how to send an idea or a problem** (> "agregá una sección nueva al final que sea
  cómo mandar feedback"): the demo of the footer's Contanos, from the question about who sees all this. Then where
  the idea goes, a joke of the owner's on himself, drawn as he asked: a white man with dark brown hair, a short
  beard and glasses, whole from the start, in the middle of a living room, his name on a tag on his chest
  (> "La persona tiene que tener un tag en el pecho, sutil, que diga 'Mariano'"). As the voice says he will read
  it with much interest, the idea gets to him as a sheet of paper and his eyes go along its lines. He walks to
  the right while the voice says how much he cares (> "Durante esa narración Mariano tiene que empezar a
  caminar y al terminar esa oración el papel ya tiene que estar en la basura"), staying in the middle and the
  same size while the room goes by under him (> "que se mueva el living
  room, como si la cámara estuviera siguiendo a la persona"), until there is a bin, and throws the sheet in. Then
  he says "¡Ésta que lo voy a hacer!" in a bubble that comes out of him, and when it is gone, "Estos hippies se
  creen que soy su empleado". The scene stays six seconds after its voice for the two (`IntroVideo::LINGERS`).
- **Then a sign with his thanks, and there it ends** (> "un cartel similar … pero que diga: ¡Gracias por bancarse el
  video! Los quiero. Y que dure 6.5 segundos y ahí termine el video"): the picture of him gives way to it once
  the voice is done, as the welcome's sign, and the last scene stays after its voice for it, silence put at the
  end of the voice as between scenes.
- **A silence goes where the voice is quiet, not halfway between two words' times** (> "el audio, nuevamente,
  se rompe en esta parte del video"). The times ElevenLabs gives run late: halfway between the last word of a
  scene and the first of the next was inside the next word, so its first 150 ms played before the silence and
  were missing after it. The recording now looks at the audio around the pause and cuts in the middle of its
  longest quiet stretch (`IntroVideo#quiet`), and the next scene starts from there.
- **One scene can be said again alone.** When he changed a few words of the first scene and nothing else, having
  heard the rest and liked it, only that scene was spoken again and put in place of the take's first, cut where
  the silence after it starts and brought to the old one's loudness, and every later word moved by the
  difference. Done by hand that once: `intro_video:record` still speaks it all, as one text.
- **The music's joins fall under the voice.** The track has a quiet end and start, and where it was played
  again fell on the last sign: each copy is now cut at 128 seconds, before its end, so the joins are at about
  2:05 and 4:10, both while the voice speaks in this take.
- **The music comes up when the voice is silent** (> "justo en esa parte se corta el audio (hasta la música de
  fondo)"). It hadn't cut: it played at the one low volume it has under the voice, which in ten seconds of
  silence sounds like nothing. It now plays at 20% of its volume alone and is ducked to about a tenth of that
  under the voice, coming back up over a second of silence.
- **It opens on a welcome, and that is what shows before it is played** (> "lo que se vea apenas cargás la página,
  sea un mensaje de bienvenida"): "¡Bienvenido!" and nothing else, the first scene's first second. It named the
  app, and so did the app's icon after it, until he said the app has no name yet (> "Poné solo ¡Bienvenido!
  Todavía no tengo decidido el nombre de la app").
  The first scene's title over the picture named it too: it reads "La idea de la app" now, until the next
  scene's "La página principal".
  The video stood on the end of its first scene until then; the controller now stands on its start, and the first
  scene doesn't fade in.
- **Then where all this was kept, around the frame** (> "el logo de WhatsApp, el logo de Gmail, el logo de Word,
  Excel, una persona, biblioratos, etc."): eight small pictures, each with its name. The one the voice names grows
  and shrinks back as it is named. The app's icon, a square with mountains and a condor (> "tipo ícono de app de
  Android"), shows in the middle before "ahora podría estar acá", and as the voice says it every picture goes into
  it. The pictures of other products are drawn in the partial, plain, to be told apart; none is the product's own
  logo file.
- **The home page is a scene of its own, after the first** (> "Se ve el listado de las empresas, se espera 2
  segundos y ahí continúa el narrador"): the real companies, read from the database as the home page lists them
  (> "Que el video tenga las empresas de verdad (las cuatro)"). It is looked at for two seconds before its voice
  (`IntroVideo::WAITS`), which says his new sentence about the page; then the first company is pressed and its
  page slides in. The sentence came in the cards' scene of his script, and was given a scene so the slide falls
  between the two.
- **Between two pages of the app the scenes slide as the app's pages do** (32; > "que sea más fiel a los efectos de
  transición, como cuando hacés click en una empresa y se desliza… para mostrar la lista de tarjetas"). Each scene
  says how deep its page is where it starts and where it ends (`IntroVideo::DEPTHS`, as the pages' `data-depth`):
  to a deeper page the next scene comes in from the right, back to a shallower one from the left, and any other
  change of scene fades. So the companies give way to a company's cards by sliding, a card to its form, and the
  form goes back to its company the same way. The slide's length and easing are one pair of variables (`--slide`, `--slide-ease`) the
  app's pages and the video both use. In the demo of adding a card, the company's page and the card's form slide
  too, in the question's answer as well.
- **A pointer moves over the picture** (> "se tiene que ver el cursor del mouse cuando se mueve por la app"): an
  arrow the controller draws from the audio's second, as everything else. A scene marks what it presses and when
  with `data-cursor` (seconds into the scene, or how far into a demo's loop, `"9%"`; a `~` after it is being on
  something without pressing it), and the pointer is on the last of those, on its way to the next in the last 0.6
  seconds before it, with a ring around its tip at a press. It stays put while the pages slide, and follows what
  moves under it, as a part being dragged. A demo that changes when something is pressed changes its mark with it.
  The demos in the answers show no pointer. Not shown with reduced motion.
- **What the voice says is in the locale** (`faqs.show.video.scenes`), a title and a `says` for each scene.
- **The video sits between the welcome's two paragraphs** (> "Que esto esté arriba del video, y que esto abajo"):
  what the page is over it, and the note about where else to ask under it.
- **No subtitles** (> "Sacale los subtítulos"). The sentences showed under the picture as they were said, with a
  button to hide them; both are gone, and the page no longer carries the script.
- **The voice is recorded with ElevenLabs** by `bin/rails intro_video:record`: one request for the whole script,
  which writes `app/assets/audio/intro_video.mp3` and, in `config/intro_video.json`, when each word is said. The
  key is `elevenlabs.api_key` in the credentials, and only that task uses it. Changing a sentence is editing it and
  running the task: > "Es probable que el audio haya que recrearlo todas las veces, eso está bien." A recording is
  about 1,100 characters of the account's credits.
- **The voice is "Cozzetti"**, the owner's own cloned voice in his ElevenLabs account, on Eleven v4. The stock voices
  are English speakers reading Spanish; an Argentine one from the library, or a cloned one, needs a paid plan to be
  used through the API.
- **A move of the video's own picture hangs on a word, not on a second** (`IntroVideo::Scene#at("papel")`), so a new
  recording needs no retiming. A word the scene no longer says is an error when the page renders, which the tests
  catch.
- **The page only shows the video while the recording says what the locale says.** A test fails when they differ
  and names the task to run.
- **It lasts what it has to** (> "ignorá cualquier límite de tiempo del video que te haya dicho. Ya no me importa
  eso. Que dure lo que tenga que durar"). It was 90 seconds (> "No más de 90 segundos"), then four minutes, with a
  test and a task that refused more; both are gone. It runs 4:47 now. The music is the same track, played over
  and over with a crossfade for five minutes, and the mix starts it over if the video ever lasts longer.
- **Rioplatense, with a couple of insults**, as the welcome's sun talks (56): > "Un par de insultos son muy
  bienvenidos." What it says now is the owner's own rewrite of the first script, recorded as he wrote it but for the slips of
  typing that change how a word sounds.
- **The audio is fetched whole before it plays**, once the welcome is on screen: served without byte ranges, as the
  development server does, it can't be jumped through.
- **The stage is as tall as the tallest moment of any scene**, which the controller finds by running each scene
  through, so the page under the video doesn't move while a demo grows.
- Leaving the welcome for another question stops the voice; coming back, the video stands where it was.
- With reduced motion the demos stand still, as they do in their answers, and the voice and the scenes go on.
- **Quiet music under the voice** (> "ponele música"), mixed as his narrated videos are: a track from Pixabay
  low under the voice, fading in over 2.5 seconds and out over the
  last 4, with the voice brought to -16 LUFS. It is lift music, and quieter under the voice than the 10% those videos use
  (> "que la música esté un poco más baja, y sea de tipo ascensor"); the first track was a calm acoustic guitar.
  No credit for the track anywhere; its license asks for none.
- **The page still plays one audio**, the voice already over the music, so the audio stays the clock and the
  player didn't change. `IntroVideo#mix` makes it with ffmpeg from the voice as it was spoken and the track, both
  kept in `lib/intro_video`, out of the assets so neither is served alone. Recording mixes at its end;
  `bin/rails intro_video:mix` mixes alone, so another track or volume costs no new recording. ffmpeg is needed
  only on the machine that records, never where the app runs.
- **The stage is no taller than it needs** (MAR-7's branch): it is as tall as the tallest moment of any scene, so
  one tall scene leaves an empty band under all the others. The cards' scene showed seven cards and was the
  tallest by far (659px against 385 to 584); it shows five, and the stage went down to 584px, set by the
  assistant's growing answer. The search's window takes whatever height is left under its title, so its cards
  always reach the bar. > "no se aprovecha el alto del espacio del reproductor… revisalo completo para ver cuál de
  las 2 opciones conviene"
- **The video's copies say what the page says**: the scene of the questions lists them with the sidebar's own
  helper (`faq_label`), Claude's mark included, and a test compares the two; Enviar in the Contanos modal shows one
  word at a time, so it is as wide as the app's button. > "Asegurate que esas diferencias no pasen más"
- **The closing sign**: the thanks, a heart, "Los quiero", that the app is new and lacks a lot, and that feedback
  helps a lot. The voice says "podés apretar el micrófono", no longer where it is.
- **Second round on the video** (MAR-7's branch):
  - The three dots' menu in the cards' scene stays open about a second and a half: the dots are pressed at
    "agregar más información" and Agregar tarjeta as "tocás en Agregar tarjeta" ends. > "esta parte pasa
    demasiado rápido"
  - The search's microphone glows while the voice says it can be used, gone before "ahorrás"; the voice then says
    just "Por ejemplo:" before what is said aloud ("…que trabaja en el campo de San Luis"), and the microphone is
    pressed there.
  - The widget's question is the voice's own words, written a word at a time as they are said, whole, the box
    growing instead of cutting it with "…".
  - Enviar says "Enviando…" while it sends, as the app's does (Turbo's submits-with); it was showing nothing, a
    bare circle, because an element hidden with display none doesn't run its animations.
  - The owner comes in slowly over the modal's thanks, so it is read; the last scene goes on from the idea's with no
    fade (`IntroVideo::JOINS`), the owner by the same bin; and both his pictures are as tall as the stage, the
    drawing scaled and cut at the sides, no taller than about square on a phone. The video is as long as before.
- **The questions' scene shows the assistant**: once the voice has said what the page has, it says the assistant
  is right there and knows the questions; its round button, in the corner the whole scene, is pressed, and its
  panel opens empty, from the page's own partial (assistant/_intro). Then Mariano and the balls. The closing sign
  stands in the middle of the picture's height. > "que después mencione el asistente que está en el mismo menú de
  preguntas frecuentes… que el botón para abrir el widget esté siempre presente, pero no se menciona hasta el
  momento que se explica"

## 72. Eleven kinds, each saying on hover what goes in it, and the card's page shows its kind

> "Novedades no me gusta, porque dejan de ser novedades con el tiempo." Then, from a list of ten proposals:
> "Personal de empresa (no personal solo), para que sea claro", Contratos, Seguros, Legales, Proveedores, and
> "Contactos, para separar de personal de la empresa". "Al hacer hover, aparezca una descripción de lo que significa
> cada uno […] que no sea muy largo, sino claro."

- **The kinds**, in this order: General, Decisiones, Trámites, Finanzas, Propiedades, Personal de empresa, Contratos,
  Seguros, Legales, Proveedores, Contactos. Novedades goes, its cards to General. Left out from the proposals:
  Impuestos and Bancos (they're Finanzas), Juicios (it's Legales), Incidentes (news again, like Novedades).
- **A name can be 20 characters**, up from 15 (decision 47), for "Personal de empresa".
- **Each kind has a description**, a column of `kinds` beside its name, both in `db/seeds.rb`, which brings the
  kinds already there up to date. One line, saying what goes in it and, where two could be confused, which one
  (Contactos sends the employees to Personal de empresa).
- **It shows on hover** in a dark tooltip like "Publicar"'s (decision 65), under the kind's pill: in the list, on
  the card's page and in the frequent questions' "what a card is", after a moment, so running the pointer down the
  list doesn't flash one per row. On the form, beside every kind in the menu at once, so the description helps to
  pick; not on the form's pill, the kind already picked, which got in the way while writing the card ("sacá el
  tooltip del tipo seleccionado cuando se está creando o editando una tarjeta", in the app and in Claude's chat).
- **In the list the pill is inside the row's link**, above the link's cover so it can be pointed at, so a click on
  it still opens the card.
- **The card's page shows its kind as the list does**: the kind's icon in its colour on a tile left of the title,
  with "Actualizada" under the title, and its name after the title in the form's pill, without the arrow.
- **The cards already there were sorted again** into the new kinds, in the seed folder (outside the repo) and in
  the database, by what each one is about: the "Con quién hablar" cards became Contactos, a rent Contratos, an
  employee's leaving Personal de empresa, a police report and a power of attorney Legales, a service and a lawyer's
  fees Proveedores.

## 73. Production runs on an Oracle Cloud Always Free VM in São Paulo, at affariferrari.family

> "Hace todo vos. El paso que te sea imposible de seguir, avisame y lo completo."

The comparison is in `docs/hosting.html`.

- **Where:** an Oracle Cloud Ampere A1 VM (2 OCPU, 12 GB of RAM, 100 GB of disk), Ubuntu 24.04, in São Paulo, the
  account's home region. Always Free, so it costs nothing; four users never need more. Getting one took a few hours
  of retries ("Out of host capacity"). The account is on Pay As You Go, which keeps Oracle from reclaiming an idle
  free VM, with a budget alert by mail at US$ 1 a month, actual and forecast, so anything that starts costing money
  shows up at once.
- **How it's deployed:** Kamal, as Rails ships it, with the registry on the server (`localhost:5555`) and an arm64
  image. Postgres 17 runs as a Kamal accessory on the same VM, reachable only from the server itself, with its data
  in `~/orgnotes-db/data` on the host. Its password lives in the credentials (`database.password`). Backups have a
  volume of their own (`orgnotes_backups`), apart from the uploaded files.
- **Address:** `affariferrari.family`, registered at Cloudflare. Its DNS is Cloudflare's with the proxy off:
  kamal-proxy gets the Let's Encrypt certificate itself, so there's no second TLS hop to configure. Rails answers
  only for that host (`config.hosts`), except `/up`. The Google sign-in client and the Claude connector (`/mcp`)
  use that address.
- **Data:** production started from the seed folder (`bin/rails db:seed` with `ORGNOTES_SEED_DIR`), not from the
  development database, which only adds test data.
- **Backups off the server:** every night's also goes, encrypted, to Cloudflare R2 (decision 90).

## 74. Every merge to main deploys itself to production once CI passes

> "Armá el deploy automático al mergear a main"

- **Where it runs:** a `deploy` job at the end of `.github/workflows/ci.yml`, only on pushes to main, after the
  scans, lint and tests pass. A red main never ships. One deploy at a time (`concurrency: deploy`), and a queued one
  waits instead of cancelling the running one.
- **How:** the same `bin/kamal deploy` as by hand, on GitHub's `ubuntu-24.04-arm` runner, so the arm64 image is
  built natively. Kamal keeps the registry on the server and reaches it through SSH, as it does from a laptop.
- **What it costs:** nothing. The repository is public, so GitHub Actions minutes are free, arm64 runners included.
- **Secrets:** two repository secrets. `RAILS_MASTER_KEY` is written to `config/master.key` on the runner, so
  `.kamal/secrets` stays as it is. `SSH_PRIVATE_KEY` is a key made only for this, in the server's `authorized_keys`
  for `ubuntu`, so it can be revoked without touching anyone's own key. The server's host key is pinned in the
  workflow, never accepted blindly. Secrets never reach pull requests from forks, and the job never runs on a pull
  request.
- Deploying by hand with `bin/kamal deploy` still works, for a fix that can't wait for a merge.

## 75. A ? beside the avatar opens the frequent question each page is most about

> "/html-alternatives para tener un signo de pregunta para ir al FAQ." Then, on option 7: "esta me gusta. Que esté en
> todas las páginas. Pero que en cada página redirecciones a una de las preguntas que más asociadas esté la página."

- **Round** (`~/general/faq-button-alternatives`, 10 options plus "Now", on the home page): 1 the app's ? icon, ghost,
  2 a ? disc twin of the avatar, 3 a white disc with a hairline, 4 a smaller faint ?, 5 an "Ayuda" pill, 6 the word
  "Ayuda" alone, 7 the ? and the avatar in one white capsule, 8 a tiny ? badge on the avatar, 9 a ? in the greeting's
  handwriting, 10 a ? in a dashed ring.

  **Picked 7, "Shared capsule"**, picked from 10 proposals: the app's ? icon in the accent blue and the avatar side
  by side inside one white capsule with a soft shadow, on every page that has the avatar.
- Each page opens the question it is most about: home the welcome (with the video), a company the one on finding
  things in it, a card the one on what a card is, the card form the one on who sees a card while it's written, the
  assistant's proposal the one on the assistant writing a card, settings the one on who can see all this.
- The frequent questions' own page has no ?: it would open the page it is on. The avatar menu keeps "Preguntas
  frecuentes" too, and the welcome's bubble still points at it there.
- **Its size** (`~/general/faq-capsule-size-alternatives`, 4 options plus "Now", on a company page): the capsule was
  42px beside 35px pills. 1 the capsule down to the pills, 2 the pills up to the capsule, 3 both at 38px, 4 a
  capsule with no rim. > "Que se respete el tamaño en todas las páginas"

  **Picked 1, "Capsule to pills"**, picked from 4 proposals: the capsule is 35px tall on every page, with a 2px rim
  around a 31px ? and a 31px avatar. The avatar alone (the frequent questions' page) stays 36px.

## 76. The intro video loses its undo scene and some words, ends its first scene on a question, and is just over four minutes

> "Que me recomendarías recortar del video, sobre todo si hay algo repetitivo?" Then, with the script edited in a
> local page: "lo de deshacer directamente borralo. Solo confunde".

- **No undo scene.** Editing already says nothing is lost, with the history, and undo said it again with
  another tool; the nightly copy went with it. The question about getting back what was deleted keeps its demo.
  The editing scene now slides back to the company's page, where the search starts.
- **Shorter search, widget and security** (his text, as he wrote it). The search's spoken example is one line,
  "del gordo, borracho, medio ciruja que trabaja en San Luis", and it ends on "Magia negra". The widget says
  "tocá el botón del asistente" instead of where the button is. The security scene lost "más vale prevenir que
  lamentar": its cards are thrown from "seguridad" to "así", and the padlock shuts at "preocupes".
- **The first scene says what the app does: gather, find, sum up** (> "quiero dar a entender lo que puede hacer
  la app, que es recopilar info y ayudarlos a encontrarla o resumirla rápidamente"). Of three proposals he took
  the one that names all three, with "podría" kept: "juntar toda la información de las empresas en un solo lugar,
  y que encontrarla, o pedir un resumen, sea cosa de segundos". The places it was kept stay as the scene names
  them, so its pictures grow on the same words; the app's icon shows at "alguien", which took the place of "alguno
  de nosotros".
- **The first scene ends on one of the family asking the app**, the third of five endings proposed in a local page
  ("Una charla, como en WhatsApp"), as a nod to the "miles de grupos de WhatsApp": the same chat, now with an
  answer. The voice adds one sentence, "Y lo mejor: le preguntás lo que quieras, y te contesta." (> "Y lo mejor:
  le preguntás lo que quieras, y te contesta. Usá eso."). It replaced "Y en vez de preguntar en el grupo,
  le preguntás a la app.", which he turned down after seeing ten proposals.
  - Right after "acá" the app's icon goes up and shrinks (to 20% of the frame's height, ×0.62, in 0.7 s), to leave
    room below.
  - **The woman asking** is drawn in a circle from a photo he gave: long light-brown hair with bangs, a smile, a
    blue, violet and pink scarf, a dark top (`faqs/intro_video/_woman`). She shows just before "preguntás" and her
    white bubble at it, and her mouth moves while it shows, a second and a half.
  - **The chat**: three dots, the assistant thinking, from 0.8 s after the question until the answer, which comes
    as the voice says "contesta" in a bubble on the right with the assistant's gradient (decision 23). The scene
    stays three and a half seconds after its voice (`IntroVideo::LINGERS`), so the answer can be read before the
    next one. It came at the end of the voice and stayed six seconds at first, which was too long with only the
    music (> "esta parte se queda sola con la musiquita por demasiado tiempo").
  - **A real question and answer, in the locale** (`faqs.show.video.intro.chat`): "¿Qué era el edificio de
    Construcenter?", answered with the building's history (Colón y Brown, the Hotel Sudamericano of 1908, the Gran
    Hotel Atlántico, a shopping centre, empty since 2005). It is a conscious exception, his choice, to "real company
    data never goes in the repo": it is the building's public history, kept as municipal heritage, not amounts or
    personal data. Everything else the video types or answers stays made up.
- **The widget asks about Altair** (> "que ahí diga Altair, no Aldebaran"): its placeholder names the second
  company the home page lists, so it isn't the company every other scene shows.
- **The video shows four companies, never one added later** (> "No agregues ninguna empresa nueva al video. Van a
  ser 4 por mucho tiempo."). A test company made in the development database had become a fifth row on its home
  page. `IntroVideo#organizations` takes the first four made (`IntroVideo::COMPANIES`), listed as the home page lists
  them, so a company made after them, for a test or for real, never turns up in it. No names in the code: the
  companies are still read from the database.
- **The last heart is grey and bigger** (44px, `#9a9a96`), quieter than the pink it was.
- **Less waiting** (> "cuando arranca esta parte, se demora mucho en arrancar a hablar"). The home page is looked at
  for half a second before the voice speaks of it, not two (`IntroVideo::WAITS`). The silences that the longer
  waits had put in the recording were cut out of it by hand, the voice itself untouched, so nothing was recorded
  again; the video is now about four minutes and fourteen seconds.
- **The idea's owner looks like Mariano** (> "Usá esto para la cara de Mariano", with a photo): dark hair pulled
  back with grey in it, a high forehead, a full dark beard greying at the chin, thin glasses and a wide open
  smile (`faqs/intro_video/_mariano`).
- **His last bubble comes with "porque esa es su prioridad"** (> "Cuando dice 'por que esa es su prioridad', en ese
  punto, el video ya tiene que estar en esta parte"). The joke lands on the voice's own words instead of after
  them: the first bubble shows 2.6 s before, the throw ends before it and the walk before the throw, seven steps
  instead of eight. The scene stays two and a half seconds after its voice, not six.
- **Rows that don't shrink.** The app's icon going up had been given a keyframe named as the one every row of the
  video rises with (`intro-video-rise`), so the home page's companies, the search's heard cards and the outro's
  list ended at ×0.62 (> "las tarjetas de las empresas se achican"). The icon's keyframe is its own now,
  `intro-video-app-up`.
- The recording waits up to five minutes for ElevenLabs: speaking the whole text took longer than the minute
  Net::HTTP waits by default.

## 77. A PIN after Google, asked on every sign-in and after 20 minutes without use, which lock the app

MAR-64. > "Para implementar esto. Con lo de los 20m y todo."

Closing the session after 20 minutes (70) didn't protect a computer left open: with `prompt: "select_account"` Google
lets you back in with one click. Google won't let an outside app ask for its password again either: `prompt` only
takes `none`, `consent` and `select_account`, and `omniauth-google-oauth2` doesn't pass `max_age`. What it does give
(`auth_time`, `amr`, Cross-Account Protection) tells about the sign-in but doesn't force one. So the app asks for a
PIN of its own.

- **The flow, picked from 10 proposals** (`~/general/orgnotes-pin-alternatives`): Google as before; the first time,
  "Hola, Mariano" (the flow said "Bienvenido", which is masculine: > "Ok, usá eso"), three points on what the PIN is for and four boxes; then "Repetí tu PIN" and Entrar; then
  the app, with a green toast, "Listo, tu PIN quedó guardado". Every later sign-in, and every lock, is "Poné tu PIN".
- **Asked on every sign-in with Google**, not only to unlock: otherwise signing out and in again would skip it. A new
  session starts locked (`Session#unlocked_at` is empty) and only the PIN's pages and Cerrar sesión reach it.
- **20 minutes without use lock the session instead of ending it.** The rule for use is 70's. When they're up, the
  page opens itself again and lands on the PIN, so what was on screen doesn't stay there; after it, you're back on
  the page. Nothing typed is lost, as before. Sessions open when this shipped had no `unlocked_at`, so they asked for
  it on their next request (> "Piden PIN").
- **No warning a minute before any more** (> "aviso se va"): locking loses nothing, so there's nothing to warn about.
  "¿Seguís por acá?" and the `PATCH /session` behind Seguir conectado are gone.
- **Four numbers** (> "4 números"), kept only as a hash with `has_secure_password` (> "Sí, sumar bcrypt": the one gem
  this added). Never chosen again while there is one, so whoever finds a computer open can't pick their own.
- **Not one that's guessed in the first tries**: the same number four times, or four in a row up or down (`1234`,
  `9876`). Nothing on screen says so beforehand; only choosing one of them says it's too easy and asks for another
  (> "que no se indique en ningún lado de la UI. Solo si el usuario elige una de esas fáciles, que muestre un
  mensaje"). It's said on the first step, at Seguir, not after typing it again (> "Que esa validación se haga en
  el primer form"): the page gets the list from `User::EASY_PINS`, and the server still refuses one. The FAQ's security measures do say it (> "Agregá esto a la parte de seguridad de faq"). The five tries stay the session's: getting more takes a Google sign-in each time, and whoever is at
  an open computer has the Google account open too.
- **Five wrong in a row end the session**, so the 10,000 combinations can't be tried there. The count is the
  session's; the right PIN clears it.
- **A forgotten PIN is erased by Mariano, from the console** (> "La consola"): `user.forget_pin`, which ends their
  sessions too; the next sign-in with Google chooses another. Not with Google alone, which whoever finds the computer
  open could do too.
- Live updates (Action Cable) refuse a locked session, as they refused an expired one. The Claude connector (58)
  doesn't change. The PIN is filtered from the logs.

## 78. The video's last sign says how new the app is, under a bigger heart

> "Pero fuera de joda, tengan en cuenta que la app es muy nueva y le faltan un montón de cosas. No dejen de decirme
> lo que les gusta o no, o lo que quieren que agregue o saque." Picked from 10 proposals on an options page.

- **The heart comes first and is 120px**, over "¡Gracias por bancarse el video!" and "Los quiero.", instead of 44px
  under them.
- **His words close the sign**, in the muted grey of "Los quiero.", 15px, at most 40 characters a line. They are
  only on the sign, so the voice was not recorded again.

## 79. The privacy answer is only the measures; feedback gets its own question, last

MAR-69. > "Borrá esto [the plain-words paragraph, what goes to Claude, Descargar todo] y lo del feedback, agregá un
item nuevo al final del sidebar", starting with > "Pero fuera de joda, tengan en cuenta que la app es muy nueva y
le faltan un montón de cosas".

- **"¿Quién puede ver todo esto? ¿Es seguro?" is its lead and its list of measures**, nothing after them: the
  plain-words paragraph (only the family's accounts get in), what goes to Claude and that Anthropic doesn't keep it,
  and Descargar todo are gone from the FAQ (decision 55 had them there). The measures still say the allowlist, the
  scopes and the rest.
- **"Feedback" is the last question** ("¿Cómo le hago llegar algo a Mariano?"; its texts picked from 10
  proposals, > "Malisimo los textos" for the first ones): in Mariano's own voice, it says he made the app for the
  family and it just started, asks for anything (what they like, don't understand, want added or taken out), then
  plays Contanos and the assistant's thumbs as the privacy answer did, and ends "Me llega solo a mí, y lo leo todo. O mandame un WhatsApp, pero si me lo mandás por la app mejor."
- **The two-step sign-in measure is split in two**, its email part a measure of its own: "Cuatro cuentas, ninguna
  más." names the four Google accounts, without their @gmail.com, > "La app solo acepta 4 emails de Google". They are
  written in es.yml, and a test fails when they and `config.x.allowed_emails` differ.
- The intro video's security scene shows the sidebar with the new question, so the privacy one it presses is next to
  last. Its voice doesn't change.

## 80. Every version keeps who saved it, shown under the card's title and in its history

[MAR-67](https://linear.app/marianoggf/issue/MAR-67): "Que se guarde el usuario que creó la tarjeta y editó la
tarjeta." The creator was already kept (decisions 58 and 65); who edited it was not (decision 42 left it out). Of the
ticket's open questions, the answers picked:

- **Each version keeps its author**, not only the card its last editor: the history can show who made each one. The
  card's editor is its last version's author, the one undo, redo and "Volver a esta versión" leave it on: those
  only move the card between versions, so they make no author of their own.
- **The assistant's and the connector's versions are in the name of whoever asked**, as the connector's cards
  already were. A proposal accepted is the version of whoever accepted it.
- **What came before stays blank**: versions from before this, and the card as it was when a card from before gets
  its first version, have no author. Nothing is filled in by hand. A user who leaves leaves their versions without
  one, as their published cards are left without a creator.
- **Shown in two places, picked from 10 proposals**: a grey line under the card's "Actualizada", "Creada por
  Natalia · editada por Mauricio", and each version in the history, "29/11 14:56 · Mauricio", with "Actual" moved
  down to the end of its title's line. By first name, the first word of Google's name. The line says only "Creada
  por" when the creator also made the card as it is now, only "Editada por" when the creator isn't known, and isn't
  there when neither is.
- The CSV gets an "Editada por" column after "Creada por" (decision 62), and the connector's cards an `edited_by`
  beside `created_by`, both with the full name.

## 81. What the family sees is called Affari Ferrari; the code stays orgnotes

> "En el código no importa, pero en la UI, inclusive lo relacionado con lo de MCP debería decir "Affari Ferrari"."

- The consent page says "Conectar Claude con Affari Ferrari", and the frequent question about Claude names the
  connector Affari Ferrari.
- What the MCP server tells Claude about itself is Affari Ferrari too: `serverInfo`'s title, the protected
  resource's `resource_name`, and the instructions and tool descriptions, so Claude never calls the app orgnotes when
  it talks to the family. `serverInfo`'s machine name is `affari-ferrari`.
- The installed app (the PWA manifest) and the CSV download (`affari-ferrari-<date>.csv`) take the name as well.
- Class names, the repo, the database and the docs keep orgnotes.

## 82. The card shows in Claude's chat as its form in the app, where it's changed, and only its creator publishes

> "Quiero que al hacer un pedido cómo el del html, se abra la app automáticamente … y aparezca la página de edit de
> lo creado, pero distinta a la edit que tenemos ahora, sin el asistente." Then, picking from options: "Ver + editar
> textos + Publicar", and Publicar "solo la persona".

- **An MCP App, not a tab**: a connector can't open the user's browser, but an MCP App (the `io.modelcontextprotocol/ui`
  extension) can show a page inside the chat. `create_card` and `edit_card` name the card's view
  (`ui://affari-ferrari/card`, `MCP::CardView`), and claude.ai and Claude's desktop app show the card there right
  after Claude writes it. No sign-in of its own: the view calls the connector's tools through the host, with the
  token the connector already has. Hosts that don't show views (Claude Code) get the tools' text, as before.
- **No assistant in it**: it's the user fixing what Claude wrote, and Claude is right there in the chat for anything
  bigger.
- **It is the card's form, the app's own** (since decision 124, after its page, from its "Editar"; asked next: "que
  se parezca todavía más a la app. Que sea igual o lo más
  parecido posible. Inclusive lo de editar cosas"): `create_card`'s and `edit_card`'s answers carry the form as the app
  draws it (`mcp/_builder`, from the form's own partials: the kind's pill, the title, each part's editor with its grip,
  its × and the + above it), and the view carries the app's stylesheet inline (the host's sandbox loads nothing from
  outside). The app is light, so the card is light in Claude's dark mode too, as Canva's view keeps Canva's look.
- **Everything the form does that the connector can do**: the kind, the title, every part's lines (Enter adds one,
  Backspace in an empty one removes it), parts added from the +, removed with the ×, dragged by their grip or moved
  with the arrows. Pictures, videos and documents can't be uploaded from there, and show their names, since they live
  behind the app's sign-in. It saves itself like the form: every 10 seconds after a change, when hidden or closed,
  and from the disk; each save is one `edit_card`, so one version in the card's history. There's no undo or redo:
  that's in the app, and the card's menu opens it there. A part emptied is removed when it saves.
- **Only the user publishes** (decision 58 stands): `publish_card` is visible to the view alone (`visibility: app`), so
  claude.ai and Claude Desktop never offer it to Claude, and it takes a key (the card's `signed_id` for `:publish`)
  that comes only in the answers' `structuredContent`, which is meant for the view and not for Claude's context.
  It was in `_meta` first, but Claude Desktop doesn't hand that to the view. The key is given only for the user's own
  unpublished card.
- **Claude is told what the user did** in the view (`ui/update-model-context`), so the chat goes on from the card as
  it is.
- **Claude's answer is one line**, since the card is right above it: "Tarjeta [Colmenas y miel](link) sin publicar
  creada en …", and one follow-up question ("¿Querés que cambie algo? También podés cambiarla vos desde el link.",
  decision 115). More only
  for what isn't on the card or isn't obvious. > "Qué el output sea corto, al menos que hay algo que decir que no
  esté en la tarjeta o que sea obvio." Said in the connector's instructions, Claude Desktop kept answering at length,
  so `create_card`'s and `edit_card`'s answers say it too, with the line already written.
- **When there are cards about it, the user picks, from the app's list** (> "que no asuma que quiere agregar algo a la
  tarjeta. Primero que liste las tarjetas que tienen relación con lo que el usuario está diciendo. Qué ofresca
  editarlas u ofrezca crear una nueva. Que use la interfaz del index de las tarjetas."): Claude no longer adds to the
  card that seems to fit. It calls `show_cards` with the related cards, each with why, and the chat shows them as the
  company's list in the app (`mcp/_cards`, from `topics/_entry`), the reason where a search shows the matching line,
  with the way back to the company and "+ Agregar tarjeta" on top. Claude asks one question, naming the cards with
  their links (decision 115), and writes nothing until the user answers. A row opens that card's form right there
  (`open_card`, visible to the view alone, since Claude reads cards with `read_card` and shows nothing), with "←
  Volver" back to the list. "+ Agregar tarjeta" can't create the card itself, since what goes in it is in the chat, so
  it sends the user's message asking Claude for one (`ui/message`). Claude shows the list even before the user has said
  what to add ("quiero agregar algo sobre el edificio"), and then also asks what.
- **The card and the list in the chat end with the app's footer** (> "Para todos los casos, agregá que salga [¿Una
  idea o algo que anda mal? Contanos]. Y que al hacer click vaya a la app y que se abra con el modal"). "Contanos"
  opens the page in the app of what's shown (the card, or the company of the list) with `#feedback-modal`, and the
  modal controller opens the dialog whose id is the anchor, then drops the anchor so a reload doesn't open it again.
  The view can't send the feedback itself: the form lives in the app, which knows who's writing and where from.
- **The family installs it as a plugin**, like Canva's: one install brings the connector and the command
  `/affari-ferrari`, a skill that tells Claude to use it. > "Puede también aparecer cómo un skill tipo:
  /affari-ferrari". An MCP prompt was tried first, but Claude Desktop doesn't list a connector's prompts under "/"; it
  lists skills. Canva's plugin comes from Anthropic's directory; ours, private to the family, comes from a marketplace,
  the public repo `marianoggf/affari-ferrari` (> "Me interesa 2 […] quiero seguir pudiendo cambiar el comportamiento
  desde este repo de Rails"). It's edited here, in `claude_plugin/`, and a workflow copies that folder there on every
  push to main. Only the skill and the connector's address live in it, never company data: how Claude reads, writes
  and answers stays in the app's instructions and tools, changed with each deploy. Anyone can install it, and gets as
  far as the Google sign-in. The developer installs a second plugin from the same marketplace, `affari-ferrari-local`,
  the same way: it brings only the skill `/affari-ferrari-local`, which uses the local connector (`affari-ferrari-local`,
  added to Claude Desktop's config, since only a connector running on the machine reaches its `localhost`), while
  `/affari-ferrari` always uses production. > "Si escribo "Affari Ferrari" solo o "/affari-ferrari", entonces es
  prod, Si escribo "Affari Ferrari loca[l]" solo o "/affari-ferrari-local", entonces es local". Asking on every chat
  which one to use, or exposing the local app through a tunnel so one plugin could hold both, were set aside (> "No, es
  un overkill"). The family sees the local plugin in the marketplace, but without the local connector it does nothing.
- **The page is one ERB template** (`app/views/mcp/card_view.html.erb`) that talks JSON-RPC over postMessage by hand,
  no SDK, so no Node. Its greeting is `ui/initialize` with `appInfo`, and it reports its height only after
  `ui/notifications/initialized`: with `clientInfo`, as an early example in the spec had it, Claude Desktop showed
  nothing. What fails in it goes to the host's log (`notifications/message`).
- **Tried locally** with a page that plays the host (the real endpoint, a token, the view in a sandboxed iframe);
  claude.ai itself can only reach it once it's deployed. For Claude itself, Claude Desktop reaches the app on this
  machine through `mcp-remote` (a `claude_desktop_config.json` entry).
- **The copy on a developer's machine says so** (`config.x.local_copy`, development only): it's "Affari Ferrari
  (local)", and its instructions tell Claude to use it only when the message says "local" ("En Affari Ferrari local,
  anotá…"), since production's connector can be on in the same chat with the same name and tools.

## 83. The question about Claude is two narrated videos, one to install it and one to use it

> "Generá un video para esta sección [...] Para el video, usá lo más parecido que puedas las interfaces, sobre todo
> de Claude. Para la voz del narrador y el tono, inspirate en el video de la intro. Usa la voz de Cozzetti". Then:
> "Todo el texto actual se va."

- **Its names don't say "anotar"**, since Claude does more than note things down (> "no quiero que diga "anotar",
  porque ya hace mucho más que eso"). Of twenty proposals each he took "Usar desde Claude ✻" for the sidebar and
  "¿Puedo usar la app desde ✻ Claude?" for the question. Claude's mark (`IconsHelper::CLAUDE`, its twelve orange
  rays) goes after the name in the sidebar and before "Claude" in the question, through `label_html` and
  `question_html`; the plain `label` and `question` stay for the intro video's list of questions and the assistant.
- **The answer is a one-line lead and two videos**, "Cómo instalarlo" and "Cómo usarlo", each under its title.
  Each is a video as the welcome's is (decision 71): HTML and CSS scenes, the audio as the clock, Cozzetti's voice in
  the intro's tone, and the pointer on what is pressed. Only one plays at a time.
- **Installing is claude.ai in the browser, in Spanish, light, through the plugin marketplace** (> "La idea es que
  esto funcione lo más profesionalmente posible. Y vos asumí que [...] funciona, porque va a terminar funcionando"):
  Personalizar, the plugins, Agregar marketplace with `marianoggf/affari-ferrari`, Conectar on the plugin, the app's
  own sign-in, Google's accounts and the app's consent page (decision 82), then the plugin connected. The app's pages
  are its own partials; Claude's are drawn to look like Claude's.
- **The marketplace's address copies with a press, between the two videos** (> "entre los videos agregá un campo
  que al hacer click [lo] copi[e] al portapapeles, con muy poquito texto para que explique a que parte del video
  hace referencia"): one line saying the video writes it at its second (taken from the scene's start), and the
  address, which a small Stimulus controller (`copy`) puts on the clipboard, saying "Copiada" for a moment.
- **Claude is told "Affari Ferrari", never the skill's name** (> "que no se muestre como skill (/affari-ferrari)
  sino cómo Affari Ferrari. Que sea todo lo más natural y facil de entender posible.").
- **Using it** shows a card made in the chat as its view in the app (decision 82), changed there and saved by
  itself, then published; the related cards Claude lists when there are some; and a question answered from a card.
  The chat's card keeps the app's top row; on a phone, with no room for it, the saved time goes and "Borrador" stays.
- **The music is a pulsing electronic track** (> "Elegí algo más energico y con onda tecnológica", then > "Manejalo y
  decidí vos"): "Technology Corporate" by The_Mountain on Pixabay (186320, under the Pixabay license), in
  `lib/claude_video/music.mp3`, shared by both, under the voice as the intro's is.
- **One engine, by name.** `IntroVideo.new(name)` reads `IntroVideo::VIDEOS` for its script in the locale, its music
  and its scenes' folder; `bin/rails intro_video:record[name]` and `intro_video:mix[name]` take it (intro by default).
  A video whose recording says something else than its script isn't shown, as the welcome's isn't.

## 84. The app's name, Affari Ferrari, over the home page's question and the frequent questions' title

> "para donde y cómo mostrar el título de Affari Ferrari en la página de inicio" ... "Y poné algo similar en la
> página de faq. El resto de las páginas, dejalas sin eso." "Eyebrow", picked from 10 proposals on an options page.

- **An eyebrow:** "AFFARI FERRARI" in small spaced grey capitals (12px, `--muted`), just above "¿Dónde nos metemos
  hoy?" and above "Preguntas frecuentes". The question stays the page's title; the name only says whose app it is.
- **Only those two pages.** A company's page, its cards and the settings have no name on them.
- **It is the app's name, `app.name`, in the tab too** (> "Que diga Affari Ferrari y tenga in lindo favicon :D"): the
  tab said "Empresas", and a company's page says "Aldebaran S.A. · Affari Ferrari".
- **The favicon is the app's icon from the intro video:** the sky tile with the mountains, the snowy peak, the sun
  and the condor, in `public/icon.svg`, and drawn by Chrome into the 512px `public/icon.png` (ImageMagick leaves out
  the sky's gradient). It replaces the red circle Rails ships. The layout takes both from `app/assets/images`, at
  digested addresses: production serves `public/` with a year's cache, so a browser that had seen Rails' red circle
  at `/icon.png` kept showing it in the tab. The copies in `public/` stay for the error pages, which can't know the
  digests, and for `/favicon.ico`.
- **The intro video writes it under the app's icon,** small and grey like the names under the other pictures
  (> "de forma sutil y únicamente escrita, que diga el nombre de la app, así no cambiamos el audio"). The voice
  doesn't say it, so nothing was recorded again.
- **The welcome dims it with the question,** so only the sun stays bright.

## 85. Files go to the assistant from the card's field: it opens when they're dragged over the page

MAR-66. The field under the card form takes pictures and PDFs, and the assistant does with them what the words say.
The look was picked from 10 proposals and then 3 on an options page: "Se abre + miniaturas, con blur".

- **Dragging files anywhere over the page opens the field** into a dashed drop zone ("Soltá acá para el
  asistente", "Fotos y PDF") and blurs the rest of the page under it. They can also be pasted into the field or
  picked with a clip button beside the microphone. Once dropped they wait over the text as thumbnails (the picture
  itself, or a page with a red PDF tag), each with its name and an × on hover, until the instruction is sent.
- **Only the card form's field.** Not the card proposal's field or the assistant's widget: the proposal's
  conversation gets the tool, but with no way to attach there yet.
- **Pictures (JPEG, PNG, GIF, WebP, up to 5 MB) and PDFs (up to 20 MB)**, the limits Claude reads. Anything else,
  or too big, is refused in the field, which shakes and says why under it; the server refuses it again in words to
  Claude if it got there.
- **Claude decides from the words.** A new tool, `attach_file`, puts a file on the card as a picture or a document
  part when they ask for it, or when files come with no words at all; otherwise it reads them and does what they
  ask (the tasks in a PDF, the figures in a receipt) and leaves them off the card.
- **Several files per instruction.** Each goes to Claude after "Attached file "name":", before the words.
- **Files it only read stay with the message**, so the rest of the conversation can still see them. A file put on
  the card is the same stored file, not a copy.
- **No upload progress**: the files go with the instruction's form, as the file Claude asks for already did.
- **The intro video shows it without saying it**: in the assistant's scene a PDF is carried over the blurred card
  while the voice says "resumir lo de un documento adjunto", the field opens for it, and it waits as a thumbnail
  over "Sumá las tareas que dice este PDF". The voice was not recorded again.

## 86. Deleting a card is final for users, but the card is kept; only its creator deletes it

> "Agregar opción de eliminar tarjeta. Pensar bien en las implicaciones. Usar soft deleted?" (MAR-65). The owner
> answered the ticket's open questions.

- **A soft delete in place of the real one, invisible to users.** "Eliminar tarjeta" sets `deleted_at` on the card
  (a column, no gem). To everyone, the card is gone as if deleted: there's no trash, no restore and no undo toast.
  It stays in the database with its blocks, versions (and the files they hold), conversations, and those of its
  form's draft, which move to it. Before, deleting took all of that for good, and the only way back was the nightly
  backup, by hand.
- **Recovery is Mariano's alone, from the console** (`update_columns(deleted_at: nil)`). Nothing in the app brings a
  card back, and nothing purges deleted cards: they're kept forever.
- **A deleted card is gone everywhere**, by the same path as someone else's unpublished card (decision 65): the
  `visible_to` scope and `visible_to?` leave it out, so the company's list, the search, what the assistant and its
  widget read, the connector (58), the proposals (63), the CSV download (62) and any URL to it (a 404) don't see it.
- **Working copies still go for good.** The form's draft and a waiting proposal aren't cards, so deleting the card
  destroys them as before. A new card's draft never saved into a card just goes too. An unpublished card is deleted
  like any other.
- **Offered from the card's page too**: three dots after "Editar" (and after "Publicar", when it's there, as on the
  form), with "Eliminar tarjeta" in red, as well as on the form (35). Not in the company's list. Always through the
  confirmation modal, which asks "¿Estás seguro?" after saying it goes with all its versions (it said "No se puede
  deshacer." at first: > "Qué pregunte "Estás seguro?""). Once deleted, the company's page says so in a toast,
  "Tarjeta eliminada" (> "Qué al elimar diga "Tarjeta eliminada" en un toaster"), which isn't an undo.
- **Only whoever created the card deletes it**, or anyone when it has no creator (cards from before decision 65).
  This is the first exception to decision 17's "every user has the same permissions". The button is always shown:
  for anyone else, the modal says why instead of asking ("Solo quien creó una tarjeta puede eliminarla, y “…” la creó
  …", with "Entendido"), and the server refuses the delete (`Topic#deletable_by?`, a 403).
- **The assistant and the connector never delete.** There's no tool for it. Asked to, they say so: for someone else's
  card, that only its creator can delete it; otherwise, that they can't delete cards themselves and the user can,
  from the card's three dots. The assistant reads who made the cards the user can't delete (`created_by`), and the
  connector reads `deletable` on every card.
- **The FAQ no longer mentions recovering a deleted card** ("¿Y si borraste la tarjeta entera?…" is gone from
  "Recuperar cambios"): to users, deleting is final.

## 87. Something of their own in the landscape: a glider for Mauricio, the family's Jeep for Natalia, a Strada for Cristina

> "crear animaciones de fondo distintas para cada usuario, solo por diversión" (MAR-71). The owner said what each
> gets: for Mauricio, "cada tanto, pase un planeador [...] de derecha a izquierda, suavemente. Si se acerca el mouse
> que simule una térmica y que el planeador se eleve"; for Natalia, "que se dibuje una ruta sinuosa, cerca de la
> montaña, y que pase un auto tipo una Jeep Renegade azul" with the family in it; for Cristina, "similar a lo del
> Jeep, pero una mujer de pelo oscuro, sola, con anteojos de sol, como si saliera música del vehículo [...] una FIAT
> Strada. Y en vez de la ruta que sea como por las montañas".

- **Added to everyone's landscape, not instead of it.** The condor still flies for all (66), and Mauricio can still
  shoot it (69). Mariano has nothing of his own yet.
- **Only on that user's pages** (`ApplicationHelper::LANDSCAPE_GUESTS`, by email): each is a partial in `shared/`,
  rendered for them alone, so nobody else's page carries its drawing. Their controllers (`glider`, and `ride` for
  both cars) are as small as the landscape's and load for all, as every controller does. Each is its own permanent
  element beside the landscape, not inside it: the landscape is permanent and would keep the last user's.
- **Mauricio's glider**: a small white sailplane, 125 px wide (90 on a phone), with a long, slender wing and a
  T-tail, seen from a little below, nose to the left, a blond pilot with short hair in its canopy. Every 30
  minutes to 2 hours, at random, it crosses the window from right to left in about 20 seconds, at a random height above the
  mountains, sinking slowly and rocking a little. **The pointer near it is a thermal**: within 180 px it climbs, up
  to about 70 px a second, and makes less way, and warm wisps rise from the pointer. **The higher it is, the less a
  thermal lifts it**: fully just over the mountains, then as the square of the height left above it, so near the
  top of the window it hardly moves it.
- **Natalia's family on the road**: every 30 minutes to 2 hours a winding road draws itself over the near range in 3
  seconds, a blue Jeep Renegade drives it from left to right in 16, leaning with the slopes, and the road fades
  away. Drawn as a Renegade from its side: boxy and upright, a short flat bonnet, a round headlight, the X in its
  tail lights and on its fuel cap, square wheel arches in thick black cladding, a black roof with rails. **The
  family is happy**, all looking out of the windows and laughing, heads bobbing as if singing, the children waving,
  and notes and hearts rise from the windows, just over the roof, going along with it: the father at the wheel,
  short dark hair and glasses, the mother beside him with light brown hair to her shoulders, and three children in
  the back, about 12 and 8, and the youngest, 3, in a car seat.
- **Cristina's Strada over the mountains**: every 30 minutes to 2 hours a grey double-cab Fiat Strada, smaller than the
  Jeep, drives from left to right in 18 seconds with no road, up and down the near range's own edge, its peaks and
  valleys rounded off, raising dust behind. From its side: two doors and their windows under a roof with rails, a
  steeply raked windscreen, a long sloping bonnet with a wide headlight sweeping back, the short open bed, tall tail
  lights, round wheel arches in black cladding. She drives alone, dark hair to her shoulders and sunglasses,
  laughing, head bobbing, and notes rise from the cab.
- **Rare: every 30 minutes to 2 hours, at random**, so each stays a surprise, where the condor comes every 3 to 7
  minutes. The wait starts again when the page is loaded anew (not on Turbo's visits).
- **All go on from one page to the next** (their flight or trip lives on the permanent element) and **"reducir
  movimiento" turns them off**, as the rest of the landscape.
- **Not in the FAQ for now**, as the hunt (69).

## 88. Signing in with the development button asks for no PIN

> "Hace que si es entra cómo dev, no pida el pin". "Entrar como … (desarrollo)", OmniAuth's developer strategy, only
exists in development, so the PIN (77) only got in the way there.

- **A session started with it is never locked** (`Session#developer`): no PIN to choose or type, and the 20 minutes
  without use don't lock it either, since unlocking would need the PIN again. Its pages don't watch the time left.
- **Google still asks for it in development**, so the PIN's flow can be tried there (`docs/qa/pin.md`).

## 89. The FAQ says the app can't be used from ChatGPT, Gemini or others yet

> "Agregá, en la misma tarjeta pero al final [...] La misma pregunta para chatgpt, gemini u otras [...] Y que la
> respuesta sea: no todavía. Pero si querés, pediselo al Mariano."

- **At the end of the question about Claude (83)**, after its two videos, not a question of its own: the same
  heading, "¿Puedo usar la app desde ChatGPT, Gemini u otras?", and one line in the lead's style, "No, todavía no.
  Pero si querés, pedíselo a Mariano."
## 90. Every nightly backup also goes, encrypted, to Cloudflare R2: the last 30 nights and the last 12 months

> "Hacer backup periódico completo diario." (MAR-34). The owner chose rclone inside the app over a timer on the
> server, and a Linear issue when it fails.

- **Why:** the nightly backup (step 5) lived on the same VM as the app, so losing the VM or the Oracle account lost
  the backups too.
- **Where:** a private bucket in Cloudflare R2, in the account that already holds the domain. 10 GB free and no
  charge for downloads; the copies stay well under that.
- **How:** the same `BackupJob`, once the backup is made, hands it to `Backup::Offsite`, which runs `rclone` (an apt
  package in the image and in CI, like `pg_dump`; no gem). rclone's `crypt` encrypts names and contents before they
  leave, with two passwords in the credentials (`backup.password`, `backup.salt`). Without them, or without the
  bucket's credentials (`r2.account_id`, `access_key_id`, `secret_access_key`, `bucket`), nothing leaves the server.
  **Losing those passwords makes every copy in R2 useless**: besides the credentials, they go in Mariano's password
  manager too.
- **What's kept there:** the uploaded files once, in `files/`, never removed, since a stored file never changes. The
  database as one dump a night in `daily/`, the last 30, and the first of each month also in `monthly/`, the last
  12. A dump plus `files/` is a whole restore. The server keeps its own 30, as before.
- **"Complete" is the primary database and the uploaded files.** Solid Queue, the cache and Action Cable hold nothing
  that can't be lost.
- **When a night fails,** on the server or on its way to R2, the job files a Bug labelled Infra in orgnotes' Linear
  Triage, as the app itself (no user), and still fails. A night the job never runs files nothing.
- **The bucket** is `affari-ferrari-backups`, in Mariano's personal Cloudflare account (R2 on its free plan, the card
  on file only charged past the free limits), placed by Cloudflare in Eastern North America. Its token can only
  read, write and list objects in that bucket.
- **Restoring** starts with `bin/rails "backup:download[folder]"`, which brings back the latest night (or the one
  named) decrypted: `database.dump` and `storage/`. `docs/qa/restore.md` has the steps; on 2026-12-03 a copy went up
  to R2 and came back identical, and the app opened on it with its pictures.
- **Restoring on a new server isn't rehearsed,** on purpose (MAR-86): the hard part (downloading, decrypting, the
  dump and the files opening in the app) is what the laptop run proves. On a new VM it's plain Kamal: `kamal setup`,
  `pg_restore` into the `db` accessory, the files into the `orgnotes_storage` volume, a deploy, and the domain pointed
  at it. Rehearsing that meant a second VM and the real domain away from production for a while.
- A copy for each user to keep is decision 91.
- The FAQ's security list and "Recuperar cambios" say the copy also lives off the server.

## 91. "Descargar todo" can bring the files too, in a zip; the copy in each user's Google Drive was dropped

> "Qué en vez de esto, el botón de descargar todo […] Puede ser todo en un zip y que el usuario después haga lo que
> quiera." "Agregá un checkbox para que elija agregar los videos, fotos o cualquier otro archivo, mencionando el
> problema del peso." "Si elige csv, que descargue un csv, pero si no un zip." (MAR-72)

- **Why:** so the family has its own copy, outside the server and Mariano's accounts. The first answer, a weekly
  copy of the backup sent to each user's own Google Drive, was built and tried against a real Drive on 2026-12-03,
  and then dropped: Google only lets test users through, and cancels their permission after 7 days, until the
  consent screen is published, which asks for a public privacy policy page the app doesn't have. It also meant a
  token per user to keep, a weekly job and more of Google to depend on. A button that already existed does the job,
  for whoever remembers to press it.
- **What:** the modal of "Descargar todo" (decision 62) has one checkbox, unticked: "Sumar las fotos, los videos y
  los documentos". Unticked, the download is the CSV, as before. Ticked, it's a zip: `Tarjetas.csv`, and each
  card's files in a folder per company and, inside, one per card (`Aldea S.A/Papeles/acta.pdf`). The modal says it
  can be heavy and slow, better on wifi.
- **Not the backup.** The backup holds the whole database: open sessions, Claude's tokens, everyone's PIN digest.
  The zip holds only what that user sees in the app, the same cards as the CSV, so it is theirs to take. Bringing
  the app back is still the encrypted copy in R2 (decision 90).
- **Names:** files keep the name they were uploaded with; a card with no title is "Sin título"; two with one name get
  "(2)"; characters a folder can't have become "-", and a dot at the end is dropped, since Windows refuses it. A
  file that is gone from storage is left out, so the rest still downloads.
- **How:** `Organization::Export` writes the zip with the `rubyzip` gem, which the owner approved ("Te mando mi ok").
  The `zip` command was tried first and dropped: in the image, which has no locale, it doesn't mark names as UTF-8,
  so a folder with an accent reads wrong on Windows. Files go in as they are, since pictures and videos are
  compressed already. The whole zip is built in memory before it is sent, which is fine at today's 70 MB and would
  need streaming if the videos grow a lot.
- **The modal's design** was picked from 10 proposals (`~/general/export-modal-alternatives`, "?o=1"): the sentence
  "La información es de todos, y te la podés llevar cuando quieras." first, in bold; then the paragraph about the
  CSV; then the checkbox in a bordered box, with the note about its weight under its label, which turns pale blue
  when ticked. Left in the exploration: the sentence as a headline or as the modal's title, a preview of the file,
  a switch, the checkbox in the footer, a button that names the file, and weight tags.
## 92. "Hacer un video": a beta that makes a card's narrated video, five a month per user

> "Mi idea era de darle la opción de generar un video, tipo el de intro del faq de esta app, en base a la info de un
> video. Que sea corto y que solo pueda generar 3 por día o algo así." Then: "Usemos Opus. 5 por mes por usuario." and
> "Que sea un feature beta. Que sea solo un botón en el show de la tarjeta." (MAR-9)

- **Not a video file, a video like the FAQ's (71).** Its picture is HTML and CSS played to an audio clock by the same
  intro-video controller; what it says and shows is a script kept in a new block type, `Block::Animation` ("Video
  animado"), with the voice's audio and the card's pictures it shows as its files. No outside video service, and no
  image of a video is ever generated: Claude doesn't make pictures or videos.
- **Claude only writes the script, from fixed techniques.** Nine animated templates (`Topic::Animation::Script`):
  cover, a typed phrase, a list ticked as it comes, people, a timeline, a number counting up, one of the card's
  pictures coming closer, a pin on a drawn map, and closing. A video is 3 to 8 scenes, each a technique filled in
  from the card and a sentence for the voice (220 characters at most, 1000 in all, about a minute). Claude writes it
  as structured output; the app checks what a schema can't (how many, how long, which picture) and sends back what's
  wrong, up to three times. Every technique, not five first: "Las 9".
- **The voice is Piper, free, on the server**: Daniela, an Argentine voice, from the open-source Piper. ElevenLabs,
  the FAQ videos' voice, spends credits on every character, and the plan's run out fast; Piper costs nothing but the
  server's time (a couple of minutes for a minute of voice on the VM), with a voice that sounds more synthetic. It's
  in the Docker image (`/usr/local/piper`, checked against known checksums); on a Mac it's `pip install piper-tts` in
  a virtualenv (the Mac build of the program doesn't run), at the paths `config.x.piper` says. Piper doesn't say when
  each word is said, so each scene's sentence is said on its own and the scenes hang their moves on their own start
  and length, not on words.
- **The music plays apart, in the browser**, softly and over and over while the voice does: a 90-second cut of the
  FAQ video's music. The voices are joined into one WAV in Ruby, so the server needs no ffmpeg.
- **Opus writes it**, as every call (AiModel): about US$0.15 a video, estimated, not measured.
- **A beta, on the card's page only**: "Hacer un video", with a Beta tag, in the card's three dots beside
  "Eliminar tarjeta", for everyone ("In the ⋮ menu", picked from 10 proposals: a button beside "Editar" was the
  first, and ten other places were tried). The modal's title carries the Beta tag, and what's left this month is
  five dots by the instructions' label.
  Its modal says it's a test that can go wrong, how many videos are left this month, and takes optional
  instructions. While it's made, three dots; it can be closed, and a notice follows the user until it's made (94).
  Then the video plays in the modal.
- **Five a month per user**, the calendar month in Buenos Aires. Each video asked for counts, a change too, and one
  put aside; one that failed doesn't (93). A change is asked for in the modal with instructions.
  They're called **credits**, not videos, so a change is plainly one too: "Tenés 5 créditos por mes". Before the
  field, the first video's and every change's, the modal says what it spends ("Cada cambio hace otro video y gasta 1
  crédito: te quedan 4 de 5 este mes."), even with none left on a development machine, which never runs out;
  "Llegaste a los 5 créditos" shows only when there's no field, so it never sits beside a button that still works.
  > "Agrega en esta parte una aclaración de que cualquier cambio que se le solicite va a hacer que se gaste un
  > crédito de los 5 de video." (MAR-76)
- **Then ten, and the limit unseen until it's out.** "Aumentar los límites para hacer el video a 10 y ocultar ese
  límite a los usuarios. Solamente que muestre el límite cuando se han acabado." (MAR-92) `PER_MONTH` is 10; the dots,
  "N de 10 créditos este mes" and MAR-76's lines before the field go. "Llegaste a los 10 créditos… Escribile a
  Mariano" stays as it was, the only place the number shows. The FAQ says there's a monthly limit and that a change
  counts as one, without the number. No warning when few are left: not asked for. Still one number for everyone.
  Instead of MAR-76's lines, before the field of the first video and of a change, the proposal's banner (MAR-7) in
  its warning colours: "Esto no es gratis. Cada video, y cada cambio, lo escribe Claude leyendo la tarjeta… no es
  para pelotudear." ("que haya un banner similar a ese, pero adaptado acá y al momento de pedir cambios")
- **"Ponerlo en la tarjeta" puts it first**, as one version of the card, to undo from its history; the modal says so,
  and that it can be moved from Editar. On the form it plays, and is moved or removed as a whole: it can't be
  written, by hand, the assistant or the connector. "Descartar" puts it aside and the modal asks again.
- **The CSV download (62) has what its voice says**, as text. The assistant reads it the same way.
- **Not taken**: generated pictures and videos from another service (a second provider seeing the cards, and a cost
  per image), and the assistant making videos from its field (it would change its tools and its model mid-chat).

## 93. No video stays "Haciendo el video…" for ever: it ends ready or failed, ten minutes at most

> A video asked for on "Duilio y Perón" was still "Haciendo el video…" ten minutes later: "Esta se está haciendo o
> se rompió?" Then: "Arreglalo. Hacé pruebas hasta estar seguro. Buscá edge cases y que haya un timeout que cancele
> todo o algo así (pensalo vos) para que no se quede en un estado de 'haciendo video' eternamente." (MAR-9)

What happened: the server had started before Piper's settings existed, so the voice step raised an error
`Topic::Animation#make` didn't catch (it caught three), the job died, and the video stayed `working`: it took one of
the month's five and no other could be asked for on that card.

- **Making a video ends in ready or failed, whatever goes wrong.** `make` catches every error. What the modal says
  depends on why: the script, the voice, out of time ("late"), or anything else ("error"). Piper not set up or
  missing is a voice error, not a crash.
- **Ten minutes to make it, from when it's asked for** (`LIMIT`; a video takes one or two). Each step gets only what's
  left: Claude three minutes an answer at most, with one retry of the request, and it isn't asked again once the
  time is up; Piper a minute and a half a sentence at most, and it's killed when it takes longer.
- **One still being made after its time is given up on as soon as anyone looks** (`give_up_on_late`, before the
  modal's video or what's left of the month is read): whatever made it is gone (the server restarted, the job was
  lost, the database couldn't be written). No clean-up job: it would be one more thing that can fail to run.
- **The modal doesn't wait for news that may not come.** While a video is made it asks how it's going every twenty
  seconds and once more when the time is up (the animation controller, `GET /animations/:id`), so a dropped
  connection or a dead job shows as ready or failed without reloading.
- **A video that failed never counts as one of the month's**, also after the next one puts it aside (it counted
  then: what counts is having no `failure`, not the status).
- **What's made late is dropped.** A job that finishes after its video was given up on leaves it failed; one that
  runs twice makes nothing the second time; and the modal is told about the video the user is on now, not the one
  the job was making.
- **A change that fails leaves the video it was changing.** It was put aside when the change was asked for, so a
  failed change lost a video that had cost one of the five. Now it's put aside when the change is ready; if the
  change fails, the modal shows it again with what happened.
- **One at a time.** Asking is done holding the user's row: two requests at once make one video and can't go over
  the month's five; a video goes on the card once however many times it's asked; one being made isn't put aside.
  A queue that doesn't take the job leaves the video failed.
- **Tried**: every case above in the tests, a real program in Piper's place that hangs (killed), many requests at
  once against a real database, and in Chrome a video whose Piper hangs, which the open modal showed as cancelled.

## 94. A video being made follows the user to every page, and tells them how it ended

> "Mostrar algo indicando que el video se está haciendo. Esto debería ser algo flotante que acompañe al usuario por
> todas las páginas. Cuando el video termine de hacerse o falle, que le avise al usuario. Que sea linda la interfaz y
> fácil para el usuario reaccionar en cada caso." And: "que en dev mode, que cuente los límites pero llegado al
> límite, que permita seguir creando videos, como para no estar limitado en ese aspecto." (MAR-9)

- **A notice in the bottom-left corner of every page**, the corner the assistant's button leaves free, for anyone
  signed in: one small card for each card with a video being made (a ring that turns, "Haciendo el video…"), ready
  ("Tu video está listo") or failed (why, in a few words), with the card's name. It's what
  `Topic::Animation.notices_for` gives: for each card, the video the user is on. The modal says it while it waits:
  "Podés cerrar esto y seguir con lo tuyo: abajo, en cualquier página, te avisamos cuando esté."
- **It finds out by itself, as the modal does (93).** The news comes over the user's own stream
  (`Topic::Animation#broadcast`); in case it doesn't, the page asks whether anything changed every twenty seconds
  while a video is made (`GET /animation_notices?state=…`, nothing back while it's the same). What just changed comes
  in moving, the ready one with a halo. No sound, and no notification from the browser: it would ask for a permission.
- **Each ending has its way out, in one press.** Ready: "Verlo" opens the card with the video's modal open (on the
  card's own page the modal just opens). Failed: "Probar de nuevo" asks for it again with the same instructions, and
  as a change of the same video when it was one, from whatever page; "Ver qué pasó" opens the modal, which says the
  whole reason and keeps what was asked in the field. × closes the notice of a video that ended (`seen_at`) and
  nothing else: a ready video is still in its card's modal. One being made has no ×, and can't be cancelled.
- **Two forms.** Where the window is wide enough for it to stand beside the page (1600px), a roomy card; where it
  isn't, one row as tall as the assistant's button, in its row, with "Probar de nuevo" as its icon alone. There the
  assistant's note under a card floats above it, as it does above the assistant's button.
- **The modal's body carries its card's id** (`animation-body-<id>`): asking again from the notice answers on any
  page, and the answer mustn't land in another card's modal.
- **On a development machine the month's videos are counted but never run out** (`config.x.unlimited_videos`, set in
  development only): at "0 de 5" the modal still asks, and says "Acá, en desarrollo, podés seguir haciendo".
- **What the user writes in the instructions is theirs to give.** The script's rule was "everything comes from the
  card", so a video asked for with "Duilio, aka 'el Tata'" left the nickname out: the card doesn't say it. Now what
  the instructions tell (a nickname, a fact) goes in the video as said, and what's asked for a number of times is
  said that many times. Decided while trying it, since the instruction came with the request.
- **Found while trying it: the music never played in a video Turbo drew** (a visit, or the modal's answer), only
  after a whole page load. The music's element is made in a document that loads nothing and gives up on its file
  there; the player now tells it to look again.
- **Tried in Chrome**, recorded: three cards got their video ("Vacas Hereford del campo", "Duilio y Perón" with a
  change asked for, "Hola"), the notice followed across pages and turned to ready by itself, a video whose voice
  failed in another process showed as failed without news of it and was made with "Probar de nuevo", × left the
  video in its modal, and a sixth video was made past the month's five.

## 95. A card has one video: one size for all, a summary that ends in thanks, changed or started over from its modal

> "'la app te va a avisar cuando esté' o algo similar, no me gusta esta pluralización de 'te vamos a avisar': ¿quiénes
> son ellos?" · "Que el final, una vez terminado el resumen, diga variaciones de 'Gracias por ver este video' y no
> cosas como 'cualquier duda, la revisamos juntos'." · "Que no muestre imágenes cortadas. O que se adapten a la altura
> del video o que no se muestren." · "Siempre tienen que tener el mismo tamaño [...] todos los videos tienen que tener
> el mismo size. Determinalo para todos los videos como una constante." · "Al final del modal, agregar algo similar a
> [¿Una idea o algo que anda mal? Contanos] pero con el texto específico del caso. Asegurate que si manda el
> feedback, que se mande info como la url con el id de la tarjeta y una copia del video a la tarjeta de Linear." ·
> "Si la tarjeta ya tiene un video de estos, que ofrezca editar el video existente (útil para actualizarlo), o que
> se elimine y se cree uno nuevo de cero [...] Antes de eliminar, mostrar otro modal de confirmación." (MAR-9)

- **The app speaks as the app, not as "we".** The wait says "la app te avisa cuando esté". The footer's "Contanos"
  (52) stays as it was: it wasn't asked about.
- **Every video is the same picture: 640 by 360** (`--card-video-width` and the stage's 16:9 in the stylesheet, the
  one place it's set). Where there's no room for it (a phone, a narrow column) it's the same picture smaller: every
  size in a scene is counted in `--u`, a 640th of the picture's width, so it scales whole, as a video does. A scene
  takes the whole picture and never more, so the video no longer grows from one scene to the next, and what doesn't
  fit is cut, not grown into: a list or a timeline of more than four is set smaller so it does fit. Before, a scene
  was as wide and tall as what it held, and the card's page centred it at that size.
- **A picture is shown whole.** As tall as the scene leaves over its caption and as wide as that makes it; it comes
  closer from a little smaller and stops at its size, where before it filled a frame and was cut, and then grew
  past it.
- **The video is a summary of the card, and says so; its last scene only thanks for watching.** The script's rules
  now say it: the main things, not everything; the cover may open with "Este es el resumen de la tarjeta…"; the
  closing says a variation of "Gracias por ver este video", on screen too, with no offer of help and nothing new.
  It's a rule for Claude, not a check: what the user asks for in the instructions still comes first.
- **One video per card.** A card that has one (`Topic::Animation.on_card`: its `Block::Animation`; a video the user
  uploaded isn't one) shows it in the modal instead of the question, with two ways on:
  - **"Pedir un cambio"**, to put it up to date. A video asked for while the card has one is a change of the card's:
    Claude is given its script to change. It's another video, one of the month's, seen first; "Reemplazar el de la
    tarjeta" then puts it where the old one was, in its place, as one version of the card.
  - **"Eliminarlo y hacer uno nuevo"**, which asks first in a second modal over the first. The video is taken off the
    card as one version of it, so the card's history brings it back, and the modal asks from nothing. The video
    that was made still counts as one of the month's.
- **"¿El video salió raro, o se te ocurre cómo mejorarlo? Contale a Mariano"** ends the modal once there's a video
  to see, the one just made or the card's: not before asking, nor during the wait ("esto tiene que mostrarse una
  vez que el video esté hecho"). It opens a field right there; what's sent is a `Feedback` kept with its card, filed as the footer's is.
  Its issue says the card's address, which video they had in front (the one asked for, or the card's), what was
  asked of it and how it failed if it did, and takes **a copy of the video: its script in full and its voice**, the
  WAV kept in Linear (`Linear#upload`). The video is no file (92), so there's no film of it to attach; if Linear
  can't keep the voice the issue goes without it and says so. Claude is told it's about a video, to title it well.
- **At the month's limit the modal sends people to Mariano**: more videos aren't free, but he gives more gladly to
  whoever finds them useful, for telling him how to make them better. On a development machine it says the same and
  still asks (94). There's no setting yet to give one user more than five: `PER_MONTH` is one number for all.
- **What the modal says before asking was picked from 10 proposals** (`/html-alternatives`, on a copy of the
  page): "Corto", the shortest. No "Es una prueba"; Claude with its mark, and what it does, a summary of the card;
  that it's seen before it goes on the card and can be moved there when editing; and, last, right over the field,
  that it's a beta with limited results, with its limits in the same line: under a minute, a computer's voice, it
  can be wrong. No list of what it can't do: the one that said it doesn't look inside the files was the thing to
  fix (96). At the month's limit: "Llegaste a los 5 de este mes. ¿Querés más? Escribile a Mariano…".
- **Tried in Chrome**: the video of "Duilio y Perón" at 640 by 360 on every scene, on the card and in the modal,
  and at 16:9 in a 390px and a 560px page, with its photo whole; a change asked of the card's video, then a change
  of that one, put on the card in the old one's place; the video of "Hola" deleted after the second modal and made
  again from nothing ("Este es el resumen de la tarjeta Hola…", "Gracias por ver este video."); and a note sent from
  the modal, which reached Linear with the card's address, the voice's file and the script.

## 96. The video reads the card's files: its PDFs, its Word files and its pictures

> "Sí debería mirar adentro de fotos [...] y documentos. Lo digo porque esto me llamó la atención ['No mira adentro de
> fotos, videos ni documentos']. [...] Asegurate que sí pueda, por lo menos sí saque info de pdf, words, etc. No
> videos o audios, eso lo entiendo." (MAR-9)

- **Before, Claude wrote the script from the card as text**: a file was only its name, and a picture only something
  to show. One of the modal's proposed texts said so, and that was the thing to fix, not to tell.
- **Now it's given the files themselves** (`Topic::Animation::Files`), before the card, in the same message, each
  after a line saying which it is:
  - a **PDF** as it is. Claude reads each page as text and as a picture, so a scan is read too.
  - a **picture** as it is (JPEG, PNG, GIF, WebP), by its number in the card's pictures, so a photo scene is picked
    knowing what the picture shows.
  - a **Word file (.docx)** and a **text file** as their text.
- **A .docx is read with rubyzip**, the gem "Descargar todo" brought (91): it's a zip with what it says in
  `word/document.xml`. It was first read by hand, with Ruby's own Zlib, so as not to ask for a gem; once the gem
  was there, that gave way to it. What's read is the text of the paragraphs and the tables; not headers, footnotes
  or the pictures inside.
- **What stays a name**: videos and audios (understood), an old `.doc` and a spreadsheet (no reader for them without
  another gem or LibreOffice), a picture over 5 MB (Claude's limit, and the app makes no smaller copy of a picture), a
  file that isn't in storage. The rules tell Claude never to guess what's in a file it wasn't shown.
- **One video carries so much**, documents first so the pictures never push them out: 20 MB in all (what one request
  takes), of which 10 MB of PDFs, 20 pictures (past twenty in one request Claude takes only small ones), and 60,000
  characters of each text. The PDFs are what costs: a page is some 3 to 4.5 thousand tokens, 1 to 2 US cents on
  Opus 5.5, so a card with a long PDF makes a video of a dollar or more where it was cents; 10 MB is some 140
  scanned pages. Every card of today fits: 13 have PDFs, the longest of 79 pages (5.5 MB), half of them of 3 or
  fewer.
- **If Claude doesn't take the files** (a PDF it can't open, too many pages), the script is written from the card
  alone, as before, instead of the video failing; the log says so.
- **The modal says nothing of this**: its text ("Corto", 95) has no list of what the video can't do. The FAQ says
  it, with what isn't read.
- **Tried in Chrome**, on a test card with a made-up PDF and a made-up Word file: asked with no instructions, the
  video (Haiku, half a minute to make) told what each says, the tournament's rules and its date from the PDF and
  the treasurer and the new fee from the Word file, and showed them in its scenes.

## 97. What going through production on December 3rd changed

[MAR-80](https://linear.app/marianoggf/issue/MAR-80), the bugs found trying every screen of production on desktop
and on a phone. What was picked where the ticket left a choice:

- **The app's address is `config.x.host`**, not read from `config/deploy.yml`: that file stays out of the image
  (`.dockerignore`), so reading it made every visit to the frequent questions a 500. A test keeps the two the same,
  and keeps the app from reading `deploy.yml` again.
- **The history says what each version changed** ("Cambió el nombre · Cambió: Texto, Fechas · Agregó: Videos"),
  compared with the version before it; the oldest one kept shows its title. Of the two answers the ticket offered,
  this one keeps decision 80 as it is: a proposal accepted stays the version of whoever accepted it. Marking the
  assistant's versions would need each version to keep where it came from, and is left for later.
- **On a phone, the kind's tooltip is gone everywhere**, as it already was in the kind menu: there's no hover to
  show it, and hidden it still made the page wider than the screen. The list of companies keeps hiding its kind on
  a phone, as the prototype does; what was wrong was only the "›" falling to a line of its own.
- **On a phone, a card's title in the list takes whole lines**, and its kind goes under it when both don't fit, so
  the title is never cut.
- **The note "Guardado automáticamente" goes under the time on an unpublished card**, where "· Borrador" and
  "Publicar" leave no room beside it (64); on the others it stays beside the time.
- **Right after Aceptar, the card doesn't offer another proposal** (63); the next visit does again.
- **"Documentos" opens the file picker**, as Imágenes and Videos do, and the files picked come in together, in one
  part, since a Documents part holds many.
- **A date or a number in the form is as wide as what's written in it**, the widest of its part, so the column
  after them stays straight.
- **The error pages are in Spanish**, plain pages with the app's icon and "Volver al inicio", still static files: a
  page made by the app wouldn't show when the app itself is what failed.
- **"Contanos" still files the issue while the user waits** (the modal says thanks only once it's there), but
  Claude gets 10 seconds and no retries, and each call to Linear 3 to connect and 8 to answer, so it ends before
  kamal-proxy's 30. When Claude doesn't answer in time, the issue goes as a Bug titled with the comment.
- **The narrated video writes a date the way the card does** ("12 mar 2026"), not "12/03/2026".
- **The company's "Actualizado" is its last change or its last published card's**, whichever is later, not only
  its details'.
- **Not now**: smaller copies of the companies' pictures (it needs `image_processing` and libvips;
  [MAR-81](https://linear.app/marianoggf/issue/MAR-81), done later in 98), letting older browsers in (`allow_browser` stays
  `:modern`), and making the zip of "Descargar todo" outside the request.

## 98. Logos, covers and people's pictures are shown through a lighter copy that the browser keeps

> "Servir las fotos de las empresas achicadas, para no bajar 1 MB por foto en cada visita" (MAR-81). Of the three
> ways weighed, a lighter copy made by the app, only these pictures, and an address that doesn't change: the
> proposed ones.

- **What weighed**: the logos are PNGs of 1024×1024 and the covers of 2400×360, about 1 MB each, drawn at 104 px and
  130 px high. A company's page brought some 1.9 MB of pictures, and again on each visit after five minutes: the
  page's address for a file was fixed, but it sent the browser to a disk address that changes every time and lasts
  five minutes.
- **Uploading lighter files instead** (no code) was the first thing weighed, and set aside: the next photo from a
  phone would bring it back unseen. What it was meant to save, a new gem, wasn't at stake: `image_processing` came
  with Rails in the Gemfile and libvips is in the Docker image and in CI. A Mac needs `brew install vips` to run the
  app and the tests now.
- **A copy made by Active Storage** (a variant named `display`), the first time it's asked for, and kept: WebP (it
  keeps a logo's transparency), at most 400 px on a side for a logo or a person's picture and 1800 px for a cover
  (the page's 872 px, twice, for a sharp screen). The original stays as uploaded. A picture libvips can't read (an
  SVG) is shown as it is. On today's pictures, tried in Chrome: a logo went from about 1 MB to 2 or 3 KB and a cover
  from 0.8 MB to 17 KB, so a company's page brings some 20 KB of pictures instead of 1.9 MB, and looks the same.
- **Served through Rails, at an address that doesn't change** (Active Storage's proxy route, only for these
  pictures), cached for good (Rails' `immutable`, a hundred years): the browser doesn't ask for them again. A new
  picture is a new address, so nothing stale is ever shown. The other files (a card's pictures,
  videos and documents) keep the redirect: a long video is better sent by the disk than streamed through Rails.
- **What it means for MAR-36** (files only after signing in): nothing changes today, since a file's address already
  opened without a session and never expired. But the proxy's cache is `public`, so Thruster, in front of the app,
  keeps a copy and hands it out without asking Rails: when MAR-36 puts these files behind the session, their cache
  has to become private.
- **A card's pictures aren't shrunk**: today's weigh between 12 and 360 KB (scans and screenshots). When photos from
  a phone show up there, the same variant does it: a light copy in the card, the original when opened large.

## 99. The video modal says what to keep in mind, folded under its Beta tag

> "Mejorar el modal de generación de video. Poner cosas para que el usuario tenga en cuenta, como que la voz es una
> gratuita, pero que si sirve el feature, se puede mejorar a una paga, etc." (MAR-82)

- **The beta line becomes a fold**: the Beta tag and "Qué tener en cuenta", closed, where the line of limits was.
  The modal already says what it does, what comes next, the credits and the field: a list always open would compete
  with them.
- **Five points**, the voice first: it's free and sounds like a computer, and if the video is useful, telling
  Mariano is what can move it to a more natural, paid one (decision 92: a paid voice costs per video). Then that it
  lasts under a minute, that it only looks at this card (its text, pictures, PDFs and Word files, decision 96), that
  it can get things wrong and is seen before it goes on the card, and that the music isn't chosen and there are no
  subtitles yet (MAR-77).
- **No voice is named**: "una voz más natural, paga, como la de los videos de las preguntas frecuentes", not Piper or
  ElevenLabs. The FAQ's answer about "Hacer un video" says the same.

## 100. A card's video has subtitles, turned on from CC, in the look a button next to it goes through

> "Que los videos generados en esa sección por los usuarios tengan subtítulos." Then, of ten proposals: "1 con 6 y 7
> (default on). Pero que el fondo de los subtitulos sea más transparente." ([MAR-77](https://linear.app/marianoggf/issue/MAR-77))

- **What the voice says, over the scene, low and in the middle**: white on a dark band that lets the scene show
  through, in pieces of two lines at most. Picked from 10 proposals; the others put it under the picture, in the bar,
  in a light pill, in outlined letters, or kept a band of the picture for it.
- **How they look, each viewer says, from a button after CC.** First a vertical slider beside the video for how dark
  the band is ("Que cuando CC esté on, que esta barra esté al costado del video, default al 50%"), a black pill with a
  lilac knob opened from an icon of two sliders. It read as the volume ("esto parece cómo para subir o bajar el
  volumen"), so of 10 proposals the one picked has no slider: the button is an "Aa" that looks like the subtitles do,
  over a grey that stands in for the scene, and each press moves them on to the next look. Of nine looks, asked for
  by name, put in order from the strongest band to none, the light text first and then the dark: white on black at
  75%, at 50%, on grey, on black at 25%, white outlined in black, white alone, black on white, black outlined in white,
  black alone. They start at white on black at 50%, as the band did, and the order goes on from there and round. It
  shows on a phone too, now that it's in the bar. It isn't kept: each page starts at 50% again.
- **Timed by the sentence, not the word.** Piper doesn't say when each word is said (92), but each scene's sentence
  is said on its own between known silences (`Voice::BEFORE`, `Voice::AFTER`), so a sentence's pieces share the time
  it's said by how long each is (`Topic::Animation::Subtitles`). A piece is cut at a comma or a stop when it can.
  No transcription: the text is the script's, so the videos made before have subtitles too.
- **CC in the bar turns them on and off; they're off to begin with**, and each page starts with them off: "Que el CC
  esté off por defecto" (they were on at first, as option 7). They help with a voice that is a computer's and can get
  things wrong, and with the sound off.
- **Only the cards' videos.** The frequent questions' videos stay without subtitles, as decision 71 asked.
- **The screen leans away from what the voice says.** "Que la generación de videos no ponga exactamente lo que dice
  el narrador, ya que están los subtítulos. Que sea más una sugerencia que una restricción." Claude is told that the
  voice can also be read, so the screen needn't repeat it, and to prefer showing what adds to it or sums it up: a
  leaning, not a rule, and nothing checks it (`Script#errors` doesn't compare the two).

## 101. A new card goes first in its company's list

> "Cuando se crea una tarjeta. Se pone primera en la lista en el index"

- **A new card is first, and the others move down one**, whether it was made in the form (its first save, decision
  35) or by the connector. It was last: the newest is the one most likely looked for next, and at the end of a long
  list it was out of sight. Moving the others down is a reorder, not an edit, so their "Actualizada" stays.
- **A company brought in from the data folder keeps the order it comes in**, as it did.

## 102. A draft shows in the list by its tile: dashed, with a pencil

> "para indicar cuales son los borradores acá en el index de las tarjetas". Of 10 proposals on the real list, "9 con 3".

- **The tile of a draft is white with a dashed border** in its kind's colour (proposal 3), like a card not yet filled
  in, and **a small pencil in a soft-blue circle sits on its corner** (proposal 9). Its "Borrador" after the kind
  stays, now in that blue, the one of Publicar, instead of the grey of decision 54, which read as part of the line.
- The others were a dashed or blue pill for the word, the row faded, tinted, striped or outlined, "Solo vos la ves"
  with an eye crossed out, and "Borrador" in the date's place.
- Only the list's rows: the card's page and the form keep "· Borrador" after the time as it was.

## 103. A development panel sends the landscape's animations at once and picks the sky's part of the day

> "Agregar esto en modo desarrollo [los botones para mandar el planeador, la Jeep y la Strada], entre otras cosas de
> este estilo, como cambiar entre themes (mañana, día, tarde y noche)" (MAR-78). "Que solo se aplique para el modo de
> desarrollo, para el usuario de desarrollo o marianoggf". "Asegurate que también se pueda reproducir la intro del
> sol de first time."

The test buttons of 87 were added and taken out twice; seeing an animation meant waiting up to two hours.

- **Only on a local machine, and only for the developer strategy's session (88) or Mariano's account**
  (`ApplicationController#dev_panel?`). Never in production, Mariano's account included: its route for the sky only
  exists locally, and the welcome's `create` answers 404 to anyone else.
- **Folded in the bottom-left corner**, "Desarrollo", apart from the model's slider (34), which stays bottom right.
- **The landscape**: send the condor, hunt it (the page gets the hunter's toasts of 69 until the next page), a
  shooting star at any hour, and the glider, the Jeep and the Strada. On the panel's pages all three of 87 are there,
  but none comes on its own: only from the panel.
- **The sky**: Amanecer, Día, Atardecer and Noche, each a moment of today in that part (sunrise, 11 am, sunset, two
  hours after it, `Sky.at`), so the sky, the mountains' colours and the greeting turn together; the four parts of the
  sky rather than the greeting's three. Kept in the session until "Ahora" brings the clock back. The page loads
  anew, since the landscape is permanent.
- **The welcome (56)**: "Ver la intro del sol" opens it again, so the sun's intro plays on the home page, and "Ver
  la de Mauricio" plays it with his lines (104), until it's opened again the other way.
- **Left out for now**: "reducir movimiento" (the browser's own setting, emulated from Chrome's DevTools), locking
  with the PIN, seeing the app as another user, a sample toast.
- Not in the FAQ, as 69 and 87.

## 104. The sun's last bubble asks for an answer, says its line back, and the shadow stays until it's home

> "Que no se saque el overlay hasta que termine la animación. [...] que esto tenga un highlight sutil. Además, sacá
> la x pero agregá dos opciones al usuario (cómo en el paso anterior)", with what the sun answers to each, and more
> for Mauricio.

- **The shadow and the light on the sun (56) stay until the usual sun is back**, following the sun to your avatar
  and home. Your menu stands clear over it while the sun is there. The sun's pulse is only for its start.
- **From when it sets off for your avatar until it's home, the sun passes in front of the mountains**, both ways:
  they fade out of its mask, and back once it's home.
- **The sun unfolds your menu with its hands**: it opens from the avatar's corner down and to the left as the sun
  goes down beside it, with a little give at the end.
- **"Preguntas frecuentes" glows a little** in the menu while the sun points at it: a warm background that breathes
  slowly. Nothing in the menu can be clicked while the sun is there, that item included.
- **No × on the pointing bubble.** Half a second after it (not 3), two answers of yours come out of your circle, as
  under the first question, popping in as they did: "Ok, entendido. Muchas gracias!" and "Tomatelas, sol. Gil".
- **The sun says its line back** in a bubble under it, then goes home as before: "De nada! Ojalá la app les sea
  útil!" to the first, "Anda a tomar la chechona!" to the second.
- **"Ok": a hug.** Its pointing arms go, its eyes close happy (two arches, ^^), two arms open wide from its sides
  and close round in front of it, it squeezes itself twice and three small hearts rise.
- **"Tomatelas": it puts one hand away and raises the other with its middle finger up**, shaking it a little,
  while it says everything and leaves, and puts it away as it's nearly home. Only Mauricio has it since 105.
- **To Mauricio** (`ApplicationHelper#welcome_hunter?`, the hunter of 69), the second gets "Anda a tomar la
  chechona!", then "Rubio cara de pichula granosa"; on the way back, the bubble going with the sun, "Prófugo del
  ácido fólico"; and once home, "Si te veo en la calle, te volvés en silla de rueda." Then the usual sun takes over.
  Only on his pages, and on the development panel's when played as his (103).
- The lines are the owner's own, written as he wrote them. A secret, as 69: not in the FAQ.

## 105. The sun's question has a kind way out, and the rude one is only Mauricio's

> "Quitá la x [...] que [Dale, vamos a verlo] tenga signos de exclamación. Que haga una opción nueva que sea:
> Gracias! Pero quizá luego. [...] Solo para mauricio: que estén las otras 2 opciones que tienen todos más [No se me
> cantan las pelotas]".

- **No × on the sun's question.** Everyone answers from bubbles of their own: "¡Dale, vamos a verlo!", which goes to
  the frequent questions as before, and **"Gracias! Pero quizá luego."**, which closes it for good as the × did.
- **"Quizá luego" is the kind path**: the sun says "No hay problema!", goes to your avatar and unfolds your menu as
  in 104, and points with "Cuando tengas dudas sobre la app, hacé click acá." The only answer there is "Ok, entendido.
  Muchas gracias!", with its hug.
- **Mauricio also has "No se me cantan las pelotas"**, the path as it was: "¿Sos medio cabeza de termo, ah?", the
  "Salame" pointing, and both "Ok, entendido" and "Tomatelas, sol. Gil" with his lines and the finger (104). Everyone
  else never sees those words.
- The page carries both paths' words; the controller marks the one it's on (`data-path`), and only that one shows.
  Without JavaScript it's the question alone, and each answer closes it.
- **Every line of the welcome opens its ¡ and ¿**, which the owner's keyboard can't type, and the answers carry an
  emoji, so they now read: "¡Dale, vamos a verlo! 💪", "¡Gracias! ❤️ Pero quizá luego.", "🤌 ¿Bah? No se me cantan
  las pelotas.", "¡No hay problema!", "Ok, entendido. ¡Muchas gracias! ❤️", "¡De nada! ¡Ojalá la app les sea útil!",
  "¡Tomatelas! 🖕 Sol puto, sol tonto." and "¡Anda a tomar la chechona!". The quotes above keep the words as first
  asked for.

## 106. The sun's question is a hello, Mauricio's is a jab after a thought, and its bubbles never close the menu

> "Solo para Mauricio: [...] cuando termina y la endereza que diga pero como con nube de pensamiento: 'Mamita! Qué
> cara de pelotudo.'" "bug: En algunos casos, el contextual menu desaparece".

- **Everyone's question**: "Hola 👋 Veo que esta es la primera vez que ingresás a Affari Ferrari ❤️", then, on a line
  of its own, "¿Por qué no mirás una intro primero?". The app's name comes from `app.name`.
- **Mauricio's**: "Veo que es la primera vez que entrás a la app, y por la caripela me animaría a decir que la
  tecnología no es lo tuyo 😅", then "¿Por qué no mirás una intro primero? Te explica todo como con manzanitas 🍎 y
  quizás algo entiendas 😃".
- **Before it, a thought for Mauricio**: once the sun has tilted its head and straightened it, "¡Mamita! ¡Qué cara de
  pelotudo!" in a thought cloud (rounder, in italics, joined to the sun by two little puffs), for 3 seconds, then the
  question. Changed by 109: the cloud is at the sun's left, and it stays beside the question a while before fading.
- **Punctuation and accents, as the owner asked**: "ingresás", "que la tecnología" (it was "qué tecnología"), "¡Andá
  a tomar la chechona!" and "¡Tomátelas! 🖕", besides the ¡ and ¿ of 105.
- **The bug**: a click on the sun's bubbles while it holds your menu open (its pointing, its answers, the text of any
  of them) reached the page, and the menu took it as a click outside it and closed. Those bubbles keep their clicks
  now. The question's own bubble doesn't, since Turbo needs the click on "¡Dale, vamos a verlo!".

## 107. On Mauricio's path the sun points harder, and he thanks it his own way

> "Para mauricio: 'Cuando se te llene el culo de preguntas 🙄 , hacé click acá en “Preguntas frecuentes”...
> Boludito 🤣'. En vez de: [Ok, entendido. ¡Muchas gracias! ❤️] [...] 'Ok, dale 🙂 Muchas gracias por el aviso'".

- **After "No se me cantan las pelotas"** the sun points with "Cuando se te llene el culo de preguntas 🙄, hacé
  click acá en “Preguntas frecuentes”... Boludito 🤣" (it was "... Salame.").
- **His thanks there are "Ok, dale 🙂 ¡Muchas gracias por el aviso!"**, with the same hug and the same "¡De nada!
  ¡Ojalá la app les sea útil!" back; "¡Tomátelas!" stays beside it.
- On his kind path ("Quizá luego") his thanks stay everyone's, "Ok, entendido. ¡Muchas gracias! ❤️".

## 108. Every answer folds the menu away, and Mauricio's insults come with both hands

> "Al hacer click en cualquier opción, sea quien sea, el contextual menu se tiene que ir, con el mismo efecto con el
> que aparece, pero invertido." "Para Mauricio: al hacer click en ¡Tomátelas! que cada insulto dure más tiempo, no
> mucho más though. Cuando aparece el segundo insulto, que saque la segunda mano y empiece a hacer fuck u con esa mano
> también."

- **Whatever you answer the sun's pointing**, "Ok…" or "¡Tomátelas!", whoever you are, it folds your menu away as it
  unfolded it, backwards: up and to the right into the avatar's corner in 1.4 seconds, then the menu closes.
- **Mauricio's insults last 3.6 seconds each** instead of 2.8.
- **With the second one, the hand it had put away comes back out**, raised beside the other, its middle finger up
  too, shaking a little out of step. Changed by 110: it's a new arm out of the sun's left side instead. Both go away together as it nears home.

## 109. Mauricio's thought floats at the sun's left and lingers beside the question

> "Que el 'Mamita [...]' aparezca en el costado izquierdo. Y que se demore más en irse. Pero que eso no frene al resto
> de la animación. Qué por unos instantes, ese y [la pregunta] esten al mismo tiempo y lo de 'Mamita' desaparezca
> despacio, pero no tan despacio."

- **The thought cloud sits at the sun's left**, at its height, its two puffs going up to the sun, instead of under it
  where the question comes.
- **The question comes when it did**, 3 seconds after the thought; the thought stays 1.8 seconds more beside it, then
  fades out over 0.9 seconds. Nothing else waits for it.

## 110. Mauricio gets one middle finger each side, and his question breathes

> "Que el segundo fuk u aparezca del lado izquierdo, así queda una mano en un lado y otra en la otra." "Da un br más
> así los párrafos quedan más separados."

- **The second middle finger comes out of the sun's left side**, mirroring the first, instead of the hand it had put
  away coming back on the right. Both go away together as it nears home, as in 108.
- **Mauricio's question has a blank line between its two paragraphs.**

## 111. The sight stays off the list, and on the home page the sun curses the shot

> "Que el crosshair para matar al cóndor no se ponga sobre el menú. Que cuando se mate al cóndor, en vez del toaster
> de ahora, que el sol diga: 'Pero qué pedazo de hijo de puta!'"

- **No sight over the list** of companies (any page's `.panel`) **nor over your menu**: there the pointer stays the
  usual one, and a click there doesn't fire.
- **On the home page, the sun says it**: when Mauricio brings the condor down, the sun frowns (angry eyes, brows and
  mouth), shakes for a moment and says "¡Pero qué pedazo de hijo de puta!" in a bubble under it for 4 seconds, in
  place of the toast. At night the moon has no face, only the bubble.
- **On other pages, where there is no sun, the toast stays** as 69 has it (the owner's pick of four options).
- While the welcome is on, the sun is the welcome's character, so the toast shows then too.

## 112. At night the home page's question is white

> "De noche, el '¿Dónde arrancamos hoy?' y sus variaciones deberían ser blancas, para el contraste."

- Over the night sky the question over the list is white, with the greeting's soft shadow, like the app's name and
  the greeting already were.

## 113. The sun's way up to the question takes half as long

> "Que la parte de movimientos del sol sean más cortas/rápidas así no tan aburrida." (MAR-84)

- **Every step of the welcome's start, and every move in it, takes half as long**: the sun turns round after 0.6
  seconds instead of 1.2, rises, takes the glasses off, tilts and straightens, and asks at 5.8 seconds instead of
  11.6; it smiles 1.5 seconds after asking instead of 3. Nothing is taken out, so it's the same character, only
  brisker. While it lasts the page is dimmed and nothing but the bubbles can be clicked, so each second less is a
  second less stuck.
- **The start still shows at once**: the shadow, the light and the pulses (MAR-61) begin from the first moment, as
  before.
- **Mauricio's thought keeps its time** (3 seconds before his question, decision 109): it's there to be read, not a
  move.
- **What comes after "Quizá luego" stays as it was**: the tease, the trip to your avatar, the pointing and
  the way back.

## 114. An uploaded file opens only with a session, open and not waiting for the PIN

> "Los archivos subidos se sirven por fuera del chequeo de sesión: cualquiera con el link de un archivo lo descarga
> sin entrar. La FAQ ya dice que los archivos piden haber entrado." (MAR-36)

- **Active Storage's own controllers take the app's `Authentication`**, all of them, from an initializer: the
  redirect and the proxy, for files and for their lighter copies, and the disk's address the redirect sends to. A
  file asks for what every page asks for: without a session it sends to the sign-in, with one waiting for the PIN to
  the PIN, and opening one counts as use. The addresses stay the ones Rails makes, so no view changes.
- **Not short-lived signed links**: the disk's address already lasts five minutes, but whoever has it within those
  five minutes opens the file, and the page's address never expired. The session is what the FAQ promises.
- **Links already passed around keep their address**: they open for whoever is signed in, and send anyone else to
  the sign-in.
- **The proxy's copies are the browser's alone** (`private`, decision 98 said it would be needed): with `public`,
  Thruster kept a copy and handed it out without asking Rails, so the session wouldn't be checked. The browser still
  keeps them for good.
- **The assistant isn't touched**: it gets a file's bytes from storage, never through a link.

## 115. Claude's answers after a card or the related cards work whether or not the chat shows them

> "Claude dice "ahí arriba" aunque el chat no muestre ni la tarjeta ni la lista […] Debería ofrecer el link a la
> tarjeta o nombrar las tarjetas en el texto." (MAR-87)

- **The server can't tell whether the chat shows the view**: it's stateless (decision 54), so what the client says in
  `initialize` is gone when a tool answers. Tried: claude.ai's chat says it shows views
  (`capabilities.extensions["io.modelcontextprotocol/ui"]`), Claude Code says nothing of the kind, and a
  `tools/call` carries neither, only a `com.anthropic/session` in `_meta`. claude.ai also opens other connections
  with the same token that don't say it ("Anthropic/Toolbox"), so keeping the last `initialize` per token would guess
  wrong. Through `mcp-remote` in claude.ai, and in Claude Code, there's only text. So the words Claude is given to say
  hold in both cases, and never point "ahí arriba".
- **After a card is written**, the line still has the card's title as its link, and the question ends "¿Querés que
  cambie algo? También podés cambiarla vos desde el link.".
- **With the related cards**, the question names each one as a link (> picked from options: "Linked titles in the
  question"): "¿Lo sumo a [Seguro del galpón](…) o a [El galpón](…), o hago una tarjeta nueva? También podés abrir una
  desde su link y cambiarla vos." Where the list shows, the titles show twice; a line per card with why it's related
  was set aside, since it repeats the whole list there.
- **The intro video for Claude says the same**, on screen; its voice never said "ahí arriba", so it isn't recorded again.
- **claude.ai is tried against the app on the Mac through a tunnel** (`docs/qa/mcp.md`, step 9), so it doesn't wait
  on Claude Desktop's local connector, which stops after a failure and only comes back with a restart by hand. The
  tunnel is public and the development sign-in is a button, so the app it reaches runs on a database of its own with
  made-up data only (> "Parece que el riesgo es demasiado bajo"), and the tunnel goes down when the tries end. A code
  to sign in through the tunnel was set aside as overkill. The tunnel is a free personal ngrok account, with its own
  agent and config beside Smile's, so it never touches the work one (> "que no me interrumpa o influya de ninguna
  manera en mi trabajo diario con Smile"); its fixed address lets the connector in claude.ai stay added.

## 116. A bell between the ? and the avatar lists what the others did to the cards, by day

> "Que el sistema muestre notificaciones de quién editó cada cosa. Es decir, un menú tipo campanita, donde el usuario
> puede ver una lista de todos los cambios" ([MAR-88](https://linear.app/marianoggf/issue/MAR-88))

- **Where the bell goes** (`~/general/notifications-bell-alternatives`, 10 options plus "Now", on the home page): 1 in
  the capsule between the ? and the avatar, 2 its own disc with a count, 3 a count on the avatar and the list in its
  menu, 4 a sentence under the greeting, 5 floating bottom right, 6 a "4 novedades" pill, 7 beside the app's name, 8
  a strip over the companies, 9 the faces of who changed things, 10 a count on each company's row.

  **Picked 1, "En la cápsula"**, picked from 10 proposals: the app's bell in the accent blue, inside the white
  capsule between the ? and the avatar, on every page; an orange dot on it when there's something new. On the
  frequent questions' own page, which has no ?, the capsule holds the bell and the avatar.
- **The list, open** (`~/general/notifications-list-alternatives`, 10 options plus "Now"): 1 the avatar menu's twin,
  2 by company, 3 by day like the history, 4 a drawer on the right, 5 the app's modal, 6 the assistant's summary
  first, 7 by person, 8 with before and after, 9 a page of its own, 10 a compact log.

  **Picked 3, "Por día, como el historial"**, picked from 10 proposals: under the capsule like the avatar's menu,
  each day under its heading (Hoy, Ayer, "Martes 1"), and on a line down its side each thing done with its time,
  "Mauricio editó **Alquiler a Supercanal**", and under it the company. The rounds caught the footer painted over the open list: the page (`.wrap`) and
  the footer are each a layer of their own (their `view-transition-name`), so the page now goes over.
- Of the ticket's open questions, the answers picked (each > the recommended one, but the last):
  - **Only cards**: published, edited and deleted. Not the companies, the files or the videos.
  - **All the cards one sees**, not only the ones they made or edited, and **not their own changes**.
  - **Read when it opens**: the list loads the first time the bell opens, shows what's new with its dot, and from then
    on it's read. No "Marcar todo como leído".
  - **The last 30 days.** What's older is still in each card's history.
  - **On the page's load**, not live; live updates stay with [MAR-68](https://linear.app/marianoggf/issue/MAR-68).
  - **A line opens the card's history** (> "Al historial"), or the card when it has only one version.
- **What the others hear of is a `Topic::Activity`**, a row kept when it happens, not worked out from the versions:
  publishing and deleting make no version, and a card keeps only its last 20. Only published cards make them, since
  nobody else sees an unpublished one, so a card is first heard of when it's published ("publicó"), never as
  "creó". A deleted card shows as "Mauricio eliminó **Alquiler a Supercanal**", an exception to decision 86 (> "se
  puede hacer una excepción ahí, y mostrar el título? aunque no sea clickeable? Que levante un modal que diga que se
  comunique con mariano para recuperarla"): its line opens the app's modal, "Tarjeta eliminada", which says it isn't
  lost and to ask Mariano to bring it back. What was done to it before goes from the list with it. The assistant's and the connector's edits are in the name of
  whoever asked, as their versions are (decision 80); undo, redo and "Volver a esta versión" make none, as they make
  no version.
- **What each line did, at a glance** (> "más fácil de captar los casos como Publicó en verde, editó en azul, eliminó
  en rojo. Que lo de 'X guardados' ni lo diga"). Three rounds on the real list:
  - `~/general/news-timeline-alternatives`, 10 ways to colour the action (a tinted verb, a pill, a bar, the node in
    its colour…). **Picked 4, "Icon on the line"**, picked from 10 proposals: the node becomes the action's icon in
    a circle of its colour, a check in green for publicó, a pencil in blue for editó, a bin in red for eliminó.
  - `~/general/news-timeline-icon-alternatives` and `-seen-alternatives`, 10 variations each on how a new one stands
    out (> "es claro el tema del visto. No me gusta que sea rojo"). **Picked 8, "Nuevo label"**, picked from 10
    proposals, with the icon of the first round: a new one's icon is solid in its colour and has a small blue
    "Nuevo" under its time; once read the icon is tinted and the label goes. The orange dot stays on the bell only.
  - `~/general/news-timeline-width-alternatives`, a slider for the list's width: **440px**, up from 380, still the
    screen's width less 32px on a phone.
- **A run of saves is one line**: a save by the same person on the same card within an hour of their last one
  brings it up the list, new again to whoever had read it. How many saves it took isn't said, so it isn't kept.
- When the bell was last opened is kept on the user (`news_read_at`). Everything is new to someone who never opened
  it.

## 117. The assistant proposes how to tidy up a company's cards: a list of changes, applied together, undone together

> "esta sería una re-loca. Que proponga mergear, separar, borrar, crear, etc. tarjetas de una empresa" (MAR-7). Built
> from the design page made for the ticket (`~/Desktop/index.html`), with juntar and partir in the same branch
> ("Phases 1 and 2").

- **It's asked for, never offered by itself.** Under a company's list, the card proposal's quiet note (decision 63)
  asks "¿Querés que el asistente proponga cómo ordenar las tarjetas de …?", from 6 cards up
  (`Organization::Reorganization::FEWEST`). The widget offers it too, with a button, when asked to tidy up the cards
  (`offer_reorganization`, beside `offer_card`, decision 60): the widget still writes nothing. The assistant noticing
  two cards alike and offering it on its own is for later.
- **Its own page: one change a row.** What it found in a line, then each change with its verb in its own colour
  (Juntar, Partir, Crear, Renombrar, Reordenar, Borrar), why, the cards before (faded, struck through) and after (on
  the AI's palest lilac) in miniature, and Sí / No, all on Sí at first. "Ver al lado" opens a change that moves parts
  as a card's proposal shows, what comes from another card saying "de «…»". Under them, "Pedile cambios a la
  propuesta" asks the assistant to redo the list, as on a card's proposal. "Aplicar N cambios" and "Descartar todo".
- **A change says how each card it touches ends up.** A part it keeps is named by its id and moves as it is, with its
  files: that's the new way to take a picture, a video or a document from one card to another, and the only one, since
  the assistant can't write files. Every part with files of a card it rewrites has to go somewhere, or the assistant
  is told and tries again. A part it rewrites (two lists joined) it writes anew. A card's parts change in one change
  at most, and its title in one at most, so the changes picked never step on each other.
- **It never deletes a card** (decision 86): a card a merge or a split leaves empty keeps its title, and gets a
  notice over it, "El asistente la juntó en «…»", with "Eliminar tarjeta" (the same modal, so only its creator
  deletes it) and ×. "Borrar" leaves the same notice with the reason. Deleting is still its creator's to do.
- **Applied together, undone together.** Applying saves one version of each card it touches, as an edit does, tied to
  the reorganization and tagged "Reorganización" in the history. While none of those cards has changed or been
  deleted since, the note under the list offers "Deshacer", which takes them all back, takes away the cards it made
  and its notices, and puts the order back. After that, each card goes back from its own history.
- **A card it makes is published**, unlike a new card (decision 65): what goes in it comes from cards everyone sees.
- **It's its user's alone**, one waiting per user and company, and it sees what they see: someone else's
  unpublished card is never in it.
- **It thinks harder**: `medium` effort, for this request only, since it compares every card at once (the rest of the
  assistant stays `low`). It doesn't search the web.
- **It reads the cards' files too**: their PDFs and pictures as they are and what their Word and text files say,
  read as a card's video reads them (`Organization::Reorganization::Files`, decision 96), within what one request
  carries, each after a line naming its card, block and file. They go first in the first message, the same on every
  request, so the rest of the run reads them from the cache. It doesn't hear audios or watch videos: Claude takes
  neither, and the app has no audio part. > "Que sí lea documentos, audios, PDFs"
- **No limit on how many**, unlike a card's video (5 a month, decision 92), but it warns. Without files, on Opus, a
  proposal cost $0.05 for 7 cards and some $0.12 for 20. With them, Construcenter (10 cards, 10 MB of PDFs) read
  some 105,000 tokens on Haiku: $0.09 there, some $0.70 at Opus's prices. > "esto de la propuesta que sea libre"
- **It asks first, in a modal**: Proponer under the list, "Proponer cambios" (Beta) in the company's three dots and
  the assistant's button open "Proponer cambios": what it does, as the note under the list says it, and under it a
  banner in a change's warning colours, "Esto no es gratis", that it reads every card with its files and costs tokens:
  "Usalo tranquilo, pero no es para pelotudear". Cancelar leaves it; Proponer asks for it. It's Turbo's confirm
  (data-turbo-confirm) shown in the app's modal (shared/confirm) instead of the browser's. It began as a warning,
  in warm colours with a sign, and went back to a plain modal with the banner. > "Qué el modal no sea más worning.
  Que tenga esto (unque quede repetido) y un banner con el tema de que no es gratis"
- **The company's three dots**, by the profile and the help, hold "Agregar tarjeta" (the white pill that was there)
  and "Proponer cambios" (Beta). The FAQ's demo of adding a card, which the introductory video plays too, opens them
  and presses "Agregar tarjeta"; the video's company page at the feedback shows the three dots. Claude's list of
  related cards (mcp/_cards) keeps its "+ Agregar tarjeta", since there it asks Claude for the card, and so does
  the Claude video that shows it. > "Mové agregar tarjeta a los tres puntos"
- **The note's × keeps the offer away for 15 days**, in that browser (a cookie the page reads), since the three dots
  still offer it. Only the offer to propose: the note leading back to one waiting, or offering to undo, still shows.
  > "la x, guarde en el explorador que se hizo la acción de cerrarlo y no mostrarlo más por 15 días"
- **A beta, and it says what to keep in mind**: a Beta tag by the page's title, as on a card's video, and under it
  "Qué tener en cuenta" in a white box with the AI's gradient for a border ("Borde degradado", picked from 10
  proposals). Its first point stands apart, in a change's warning colours: "Usalo con moderación", since it reads
  every file and Mariano pays. > "el primer ítem debería de decir que se use con moderación. debería llamar más la
  atención que el resto de los ítems"
- **The video's home page looks like the page, by day**: the sky over the header with the Andes and the sun, the
  greeting, the app's name and one of the questions the page picks from, then the companies standing on the
  mountains at the foot of every page (the same two ranges, `landscape_hill`). Always by day, whatever the hour,
  since the moon is lost on that pale sky and the sun makes the better first look. The other scenes needn't copy the
  app this closely. The cards' scene loses the numbers 1 to 4 over the demo: they number the answer's steps, which
  the video doesn't show. The assistant's demo no longer sends the pointer to Deshacer as the scene ends, which
  looked like it was leaving early for the next scene's corner. > "las montañas con el sol, para que dé una mejor
  primera impresión, y las montañas abajo" · "que no se adelante el mouse"
- **The bell, for a proposal applied and undone**: a card it makes is made public once filled, so the others hear
  it was published, as a card made in the app, and not that it was edited; the cards it changes are an edit each.
  Undoing it takes back what the bell told them, since in the end none of it happened; an edit of its user's own
  from before, which the applying only brought up, stays. In the Claude video, the cards Claude names are links, as
  the connector's question gives them since main changed it. > "Dale 1 y 2"
- Not now: moving cards between companies, a part on its own as a change, and the connector (Claude can already do
  most of it by asking).

## 118. PostHog counts which pages each user opens, with only numbers

> "Crear una tarjeta para ver la forma de tener registro de qué usuario visitó más qué página" (MAR-93). After the
> comparison in `docs/page-visits.html`: "PostHog es gratis? Porque lo de la faq es que es privado los temas de la
> empresa, no analitics" · "Entrá a Posthug y creemos la cuenta" · "seguí hasta que esté todo"

- **PostHog's US cloud, free plan**: one project, a year of data, a million events a month, far more than four
  people make. The account is Mariano's personal Google one, organization "Affari Ferrari". Only Product Analytics:
  no session replay, no heatmaps, no web vitals, no autocapture, and "Discard client IP data" on.
- **Sent from the server, not a script in the browser**: the `show` of a company, a card and the FAQ queue a
  `PageViewJob`, which posts to PostHog's capture API with `Net::HTTP` (`Posthog`), as `Linear` does. No gem, no
  JavaScript; Turbo visits are counted as they reach the server, and Turbo's prefetch (`X-Sec-Purpose: prefetch`)
  is not. A slow PostHog never slows a page.
- **Only numbers leave the app**: the user's id, the kind of page (`organization`, `topic`, `faq`) and the ids of
  its company and card, plus the user's name so PostHog lists people by it. Never a title, a text, a URL or a
  company's name: the FAQ's privacy promise is about what's on the cards. GeoIP is off (`$geoip_disable`), since
  PostHog would place every visit in São Paulo, where the server is.
- **Only in production**, with `posthog.project_token` in the credentials (a write-only token, safe to share).
- Not counted: drafts (they redirect to the editor), the companies' list, and what Claude reads through the connector,
  which isn't a person opening a page. Showing each user their most-visited cards is for later.

## 119. The ? only on the home page, and a card's Editar in its three dots and its corner

> "que el "?" solo esté en la página inicial." · "Qué el botón de editar esté en los tres puntitos" · "A los tres
> puntitos ese del edit agregá: ver historial. Pero que el botón este [the clock] se quede" · "que aparezca el botón
> de editar acá [the card's top-right corner], al estilo de [the pencil on a company's cover]"

- **The ?** beside the avatar is only on the home page, opening the welcome with the video. Every other page loses
  it (decision 75 had one on each, opening the question it was most about); the avatar menu keeps "Preguntas
  frecuentes" on all of them.
- **A card's page**: "Editar" leaves the top row. Its three dots open on Editar, then "Ver historial" (once the card
  has versions, as the clock), "Hacer un video" and "Eliminar tarjeta". The clock stays in the top row, opening the
  same history.
- **A round pencil** in the card's top-right corner opens the form too: a white disc with a soft shadow, as the
  company's cover has, shown on hovering the card and always on touch screens. Claude's view of the card has none.
- The FAQ's answers say where Editar and Ver historial are now, and the introductory video's edit scene presses the
  three dots, then Editar in their menu, before the form slides in. Its voice didn't change.

## 120. A card's video says what it's asked to tell, even when it's personal

MAR-94: a video asked to tell a person's sexual orientation ("Contá que … es …") left it out.

- **The script's prompt says it outright**: what the instructions ask the video to tell, the voice says, in the
  user's words, never left out, softened or swapped for a gentler word, even when it's personal (who someone loves,
  sexual orientation, health, faith, debts). The card is the family's own and private, and what its video says is
  theirs to decide. "Contá que…" is a fact to say, not a topic to hint at.
- **Why decision 94's rule wasn't enough**: the card named the person's partner, and Claude seemed to take the
  instruction as clashing with it. Run on Opus against that card, the old prompt left the fact out 4 times out of 4,
  and the new one said it 4 times out of 4. With a card that named no partner, the old prompt said it every time.

## 121. A card's proposal is offered as a company's tidying up is: three dots, a modal first, and × for 15 days

> "Que el banner de proponer de una tarjeta funcione cómo el de la página de una empresa, en el sentido de que si se
> cierra, que no vuelva a aparecer (qué el mecanismo sea igual, en tiempos y todo al otro)" · "Que aparezca un modal
> y todo con info"

- **The note's × keeps the offer away for 15 days**, in that browser (a cookie per card the page reads,
  `Topic::PROPOSAL_OFFER_CLOSED_DAYS`, the company's own number), instead of until the page is opened again
  (decision 63). Only the offer: the note leading back to a proposal waiting still shows.
- **The card's three dots offer it too**, after Ver historial: "Proponer mejoras", or "Ver la propuesta" while one
  waits, so a closed note leaves a way to it. A card with nothing in it has neither. No Beta tag: unlike the
  company's, the card's proposal isn't one.
- **It asks first, in the modal** (shared/confirm), from the note and the three dots: "Proponer mejoras", with what
  it does as the note says it, Cancelar and Proponer. No "no es gratis" banner: it doesn't read the cards' files,
  and costs cents.
- The other notes of this kind were looked at: the company's (decision 117) already works this way, and the notice
  over a card the assistant suggests deleting closes for good on the server, for everyone, which is what it's for.

## 122. A published card is shared on WhatsApp from its three dots, as text with its link last

> "Permitir compartir tarjetas, como por ejemplo por WhatsApp" · "Va a ser solo por whatsapp." · "acá el botón [the
> card's three dots]. Que abra whatsapp. Igual que en youtube." · "Que sea el icóno de whatsapp, ya que no creo que
> esto crezca."

- **Only WhatsApp**, where the family already talks (decision 16). No share sheet, no "Copiar", no mail.
- **In a card's three dots**, after "Hacer un video" and before "Eliminar tarjeta": "Compartir por WhatsApp", with
  WhatsApp's own mark rather than a line icon, since the menu isn't expected to grow a list of apps. It's in the
  menu's grey, as the other icons: > "Que el ícono sea del mismo color que el resto (excepto el de delete, obv)."
- **It opens WhatsApp**, as YouTube's share does: a plain `wa.me/?text=` link in a new tab. On the phone it opens
  the app and asks who to send it to; on the computer, WhatsApp Web or the desktop app. No JavaScript.
- **What goes** is the card as text: its title in bold (WhatsApp's `*…*`), its parts as the CSV writes them
  (decision 62, the same code), and its link last. The text serves someone who doesn't enter the app; the link, the
  family, since it opens only with a session. Pictures, videos and documents stay out, as in the CSV.
- **WhatsApp's preview of the link is the app's, the same for every card** (> "estaría bueno que al compartir por
  Whatsapp, salga una vista previa en whatsapp mismo"). WhatsApp opens the link without a session and lands on the
  sign-in page, which carries Open Graph tags: "Affari Ferrari" and the app's icon, with no description
  (> "solo borra lo de 'Lo que sabemos de las empresas de la familia.'"). A preview with the card's title was left out: the card's page would have to answer without a
  session, and since card numbers are consecutive anyone could read every title by trying them.
- **Only published cards**: an unpublished one (decision 65) has no item, so sharing never shows outside what the
  others can't see yet in the app.
- The FAQ says it under the cards' question, and its privacy answer adds that sharing takes a card's text out of the
  app by the choice of whoever sends it.

## 123. Claude puts files on a card through an upload link, not through the connector

> "No pude subir los tres PDF. Los tools de Affari Ferrari solo escriben texto […] Agregar esta funcionalidad para que
> funcione desde el MCP o plugin de Claude." (MAR-118) · "Quiero que nomás adjunte los PDF. No hace falta que los leas
> ni nada." · Asked whether the link was really the best, and what other connectors do: "Hacelo".

- **A connector can't carry a file**: all it gets from Claude is the JSON Claude writes, so a file would have to be
  written out as text, which costs about a token per byte and stops working past small files. So the bytes go
  another way.
- **A link for each file, as Slack's, Linear's and Notion's connectors do it.** `request_file_upload` takes the card
  and the files' names and answers a link for each; Claude sends each file to its link with `curl -T` from a shell
  that has it; `attach_files` then puts on the card the ones that arrived. Three steps and not two, so the card shows
  in the chat when it ends, as after every other change (decision 82), and so several files are one version.
- **The files become parts as the form makes them**, at the card's end and in the order given: each picture and each
  video its own part, the documents together in one where the first of them comes. All of them or none, as one
  version of the card, undone in the app. Claude doesn't read them unless asked.
- **A link is the permission**: it holds a signed id that lasts 30 minutes and takes one file, and the endpoint asks
  for no token or session, since a shell has neither. Until `attach_files`, the file is attached to nothing; it goes
  only on the card it was asked for, by the user who asked. An upload is an empty stored file that notes who it's
  for (`MCP::Upload`): no table of its own. One nobody attaches stays in storage; nothing cleans those up yet.
- **Where it works.** Claude Code: at once, with the files on the computer. claude.ai, Claude Desktop and the phone:
  the file attached to the chat is in Claude's own sandbox (`/mnt/user-data/uploads`, its name after a prefix), which
  reaches only a list of download sites, so each person adds `affariferrari.family` once under Settings →
  Capabilities → "Allowed websites" and asks in a new chat. Tried on a Pro account: with the site added, the sandbox
  got a 200 from the app and sent it the attached PDF.
- **When Claude can't send them**, it says so and gives both ways out, in `request_file_upload`'s own answer: add
  them on the card in the app, with its link, or allow the site and ask again. The FAQ says the same.
- **Set aside:**
  - **Claude's own file transfers** (the `io.modelcontextprotocol/files` extension, in beta): what was asked for,
    with Claude sending the chat's files by itself, but only for connectors listed in Anthropic's directory, which
    ours isn't (decision 82). The link is the piece it would reuse the day that opens.
  - **Picking the files on the card in the chat**: no setting to change, but the files attached to the chat have to
    be picked again, nothing shows in Claude Code, and whether Claude's sandbox lets a view open a file picker isn't
    documented. The next step if the setting turns out to be a nuisance.
  - **A file's web address**, which doesn't reach a file attached to the chat; **a helper installed on each
    computer**, which reaches no further than the link does; **mail or WhatsApp to a card**, another feature.

## 124. In Claude's chat a card shows first as its page in the app, and its Editar turns it into its form

> "Que se muestre mejor la información o las tarjetas dentro de Claude, porque la información se ve cortada comparado
> con lo que se ve en la aplicación real." With a photo of a new card's timeline in Claude Desktop, each line cut at
> the right edge. Then, asked whether to make the form's lines wrap or to show the card as its page: "Que sea lo más
> parecida a la app. Siempre".

- **Why it was cut**: the chat showed the card as its form (decision 82), where each line of a timeline, a list, the
  people or the todos is a one-line field, and a long text runs off its right edge. The chat is narrow, so it showed
  on almost every line. The card's page in the app lets the same text wrap.
- **The page, as the app opens a card**: `create_card`, `edit_card`, `open_card` and `publish_card` answer with the
  card's page too (`mcp/_page`, from the page's own `topics/_card`), and the view shows it first: "← company",
  "Publicar" while it's the user's to publish, and the three dots with "Editar" and "Abrir en la app"; then the card,
  with its round pencil in the corner. "Editar" and the pencil turn it into its form right there, which works as
  before, and the form's three dots have "Guardar y ver completo", as in the app, back to the page. Publishing on the
  page brings it back without "Publicar" and "Borrador", with the app's toast.
- **What the page in the chat can't do**: its files show by name, as in the form, since they live behind the app's
  sign-in; and its three dots have only what works there, not the history, the proposal, the video, WhatsApp or
  deleting, which "Abrir en la app" reaches.
- **Not done**: letting the form's one-line fields wrap. The app's own "Editar" cuts long lines the same way; it's a
  change to the app's form, for when it's asked for.

## 125. The assistant's proposals are off for everyone, behind a switch only the developer and Mariano see

> "Ocultá estos banners para todos: [the note «¿Querés que el asistente proponga cómo ordenar las tarjetas de
> Aldebaran S.A.?»] [«Proponer cambios» Beta in the three dots] [the note «¿Querés que el asistente proponga mejoras
> generales?»] [«Proponer mejoras» in the three dots]. Que sean toggleables solo por el usuario dev y marianoggf.
> Dejalos en off por defecto. Quiero simplificar la interfaz." (MAR-126) Then, asked: one switch, global, hide
> everything, and the FAQ stops mentioning them.

- **One switch, for everyone**: "Propuestas del asistente" in Configuración turns on or off, for every user at once,
  a card's proposal (decisions 63 and 121) and a company's tidying up (decision 117). It's a row of `settings`, the
  app's own settings (`Setting.current`), and starts off.
- **Only the developer strategy's session and Mariano** (`marianoggf@gmail.com`) see it and flip it, in production
  too (`ApplicationController#switches?`). The development panel (decision 101) is the same two people, on a local
  machine only.
- **Off, nothing of them shows**: neither note under a card or a company's list, nor the three dots' items, nor
  what is already underway (the note leading to a proposal waiting, "Deshacer" after one applied, the notice over a
  card a reorganization emptied or suggests deleting). The widget doesn't get `offer_reorganization` nor its rule in
  the prompt, and the buttons it left under earlier answers don't show. The proposals' own pages still open from
  their links; nothing is deleted, and turning the switch on brings everything back as it was.
- **The FAQ no longer tells of them**: the two paragraphs of the question on adding with the assistant are gone, and
  so is "Proponer cambios" in its demo's three dots. The intro video's voice never named them.

## 126. In Claude the related cards are chosen with Claude's own question, with "+ Crear tarjeta nueva" last

> "Que en vez de esto: [the related cards as the company's list, in Claude's chat], sea algo así, nativo de Claude:
> [Claude's own question, with lettered options, "Something else" and "Skip"], pero las tarjetas más la opción de crear
> una nueva (con el + prepended)." (MAR-127)

- **Claude asks, the connector draws nothing**: the picker is the client's own tool for offering choices (in Claude's
  apps, the options the user taps; in Claude Code, `AskUserQuestion`). A connector can't open it, so the connector's
  instructions (`MCP::Server`) tell Claude to ask with it: one option per related card, its title as the label and why
  it's related as the description, and last "+ Crear tarjeta nueva". The rest stays as before: Claude doesn't pick a
  card itself, asks where before what, and writes nothing until the user chooses.
- **At most three cards** (> picked from options: "3 most related"): the picker fits about four options, and making a
  new card is always one of them. Any other card can still be named through the picker's own "Something else".
- **`show_cards` and `open_card` are gone**, with the list in the chat (`mcp/_cards`) and its view's code (> picked
  from options: "Remove it"). Opening a card from a row and changing it in the chat went with them. Where the client
  has no picker, Claude asks in one line with each card as a link, the question of decision 115 without "También
  podés abrir una desde su link y cambiarla vos".
- **Not like the app, on purpose**: this is the one view in Claude that doesn't copy the app's (the standing rule of
  decision 124), since the ask is for Claude's own way of asking. The card itself still shows as its page.
- **The video on how to use Claude** shows the question instead of the list, and its voice drops "abrirla y cambiarla
  vos" (> picked from options: "Yes, re-record").

## 127. In Claude a card shows only as its form, with nothing around it but "Publicar"

> "Para simplificar cosas varias. Que en Affari Ferrari MCP, cuando se muestra una tarjeta, no muestre más que la
> tarjeta y el botón de publicar si no está publicado. Que siempre esté en modo editar. […] [the footer «¿Una idea o
> algo que anda mal? Contanos»] esto no tiene que estar nunca." (MAR-125) Then, asked: only Publicar above the card
> (> picked from options: "Only Publicar"), and the long lines wrap, in Claude only (> picked from options: "Wrap, in
> Claude only").

- **Always the form**: `create_card`, `edit_card` and `attach_files` answer with the card's form alone, and the view
  shows it right away. The page of decision 124 (`mcp/_page`), its "Editar", its pencil and the form's "Guardar y ver
  completo" are gone.
- **Nothing but "Publicar"**: above the card, only "Publicar" while it's the user's to publish. No "← company", no
  "Guardada 16:24 · Borrador" and no three dots ("Abrir en la app" went with them: the card's title in Claude's answer
  is its link). Pressing Publicar leaves "Publicada, ya la ven todos" in its place for a moment, then the row goes. The
  form still saves by itself every 10 seconds, only without saying so.
- **No footer**: "¿Una idea o algo que anda mal? Contanos" is no longer under the card. Ideas and problems are sent
  from the app.
- **Long lines wrap, in Claude only**: in the chat each line's one-line fields (a timeline, a list, the people, the
  todos) become textareas that wrap and grow, so the text reads whole as decision 124 wanted. Enter still adds the
  next line and a pasted line break turns into a space. The app's own form is unchanged.
- **The video on how to use Claude** shows the card with only Publicar above it: the glow on "borrador" moves to
  Publicar, and "Guardado" no longer shows. The voice is unchanged.

## 128. A card always opens on its form: its read-only page is gone

> "Ya que se tiene historial, ¿por qué la tarjeta no se abre siempre en modo edit? ¿Que no exista el show? Hoy por hoy
> el riesgo es mínimo porque nadie está usando la app." (MAR-129) Then, asked: the draft is made on opening, as Editar
> made it (> picked from options: "On open, as today"); everything from the page goes in the form's three dots (>
> picked from options: "All in the three dots"); no read-only view is left (> picked from options: "No, the form
> only"); the widget goes from cards (> picked from options: "Only the field under the card"); the authors line goes
> (> picked from options: "Drop it"); and a proposal's two buttons stay for now (> picked from options: "Leave both
> for now").

- **Every way to a card leads to its form**: the list, the search, the bell, the video notices, Claude's links and
  WhatsApp's all go to the card's address, which makes the card's draft, or reuses the one there (one per card, shared,
  decision 35), and opens its form. Just looking leaves nothing: a draft nobody changes is never saved into the card,
  so it makes no version and no notice in the bell. A published card still changes for everyone at once (decision 65),
  and the history undoes it.
- **The form's top row** keeps "Guardada 15:42 · Borrador", undo and redo, and Publicar, and gets the clock that opens
  the history (decision 119). Its three dots have "Ver historial", "Proponer mejoras" (while the proposals are on,
  decision 125), "Hacer un video", "Compartir por WhatsApp" on a published card, and "Eliminar tarjeta". A new card's
  form has only "Eliminar tarjeta" until its first save makes the card, when they all come. "Editar", its pencil and
  "Guardar y ver completo" are gone.
- **Publicar** saves the form into the card and opens the form again, with "Publicada. Ahora la ven todos." for a
  moment. A picture on the form opens big, as on the page. What a reorganization left on a card shows over its form.
- **Gone with the page**: the line under the title with who created the card and who edited it last (decision 80; the
  history still says who saved each version), the offer of a proposal under the card (decision 63; the three dots
  still offer it), and the assistant's widget on a card, with its answering about the open card first: the field under
  the card is the assistant there.
- **Long lines wrap, in the app too** (> picked from options: "Wrap them in the app too"): a line's text fields (a
  list's item, a task, a person and their role, what a date or a number is of, a place) are textareas of one row that
  wrap and grow, as decision 127 made them in Claude, so the form reads whole on a phone as the page did. Enter still
  adds the next line, and a pasted line break turns into a space. A date and a number stay one-line fields.
- **The FAQ and the video** follow: the answers no longer send to Editar, the demo of adding a card ends on its form
  saying it's published, and the video's scene about editing starts on the card's form and presses the clock in its
  top row. The voice is unchanged.

## 129. Everyone with a card open edits it together, and sees the others' changes as they're saved

> "Permitir a varios usuarios editar al mismo tiempo" (MAR-130), after the card always opening on its form (decision
> 128). Then, asked: the others' changes come in live, part by part (> picked from options: "En vivo, parte por
> parte"); a part someone writes in is closed to the rest while they write (> picked from options: "Se bloquea
> mientras otro escribe"); who else is in shows on the card only (> picked from options: "Sí, en la tarjeta
> solamente"); and undo takes back the card's last change, whoever made it (> picked from options: "Lo último de la
> tarjeta").

- **What the others change comes in as it's saved.** The draft is one per card (decision 35), so everyone with the
  card open is on the same form. Each part saved, added, moved or removed, the title, the kind, a save into the card,
  an undo, a redo and a going back from the history show on every other form open on it, over the card's own stream.
  The tab it came from already shows it, so it's left out: each tab says who it is with every request. What comes from
  elsewhere reaches every tab: the assistant's changes (they reached only the user's own tabs before), Claude's from
  the connector (which left an open form without its parts before, decision 58) and a proposal accepted.
- **A part someone writes in is closed to the rest.** As they type, their tab says which part, now and then, over the
  card's channel; the others grey it out, with "Escribiendo: Cris" in a pill over its corner, and can't click into
  it. It opens again four seconds after they stop, or when they leave. The title is a part for this. Nothing is
  merged letter by letter: two people can't be in the same part at once.
- **Who else is in**: their avatars, small, just before "Guardada 15:42" in the top row. Not yours, and not on the
  company's list of cards. Nothing is kept for it: each tab says hello when it opens and every 20 seconds, the others
  answer a hello they hadn't heard, and Action Cable says when a tab goes. A tab not heard of in 50 seconds is gone.
- **Undo is the card's**, as it was: it takes back the last version, whoever saved it, on every form open on it.
  The history still says who saved each one.
- **A save is whoever's tab saves it**: the form saves into the card every 10 seconds when its own user changed
  something, so a version with two people's changes is in the name of whoever's save made it.
- **Someone else's unpublished card** is never open on anyone else's screen (decision 65), so what's sent about it
  reaches only its creator's tabs.

## 130. In Claude the whole box is the card, with Abrir en la app, Descartar or Eliminar, and Publicar on its kind's line

> "Que lo que se muestra a través del MCP sea así: el cuadro entero es la tarjeta (no una tarjeta sobre un fondo), con
> una opción de descartar si la tarjeta no está publicada y de eliminar si está publicada, que hagan lo mismo al mismo
> endpoint, y un botón de ir a la app." (MAR-132) Picked from proposals: the actions with words, on the line of the
> kind ("En la línea del tipo"). Then, asked: someone else's card shows no Eliminar (> picked from options: "No se
> muestra"); both ask first (> picked from options: "Los dos confirman"); after it a line stays and Claude is told (>
> picked from options: "Una línea y avisar"); and Abrir en la app opens the card in a new tab (> picked from options:
> "La tarjeta, pestaña nueva").

- **The box is the card**: no grey around it and no second card inside; the form fills Claude's frame. This changes
  decision 127's "nothing around it but Publicar".
- **On the kind's line, on the right**, each with its icon and its word: "Abrir en la app", which asks Claude to open
  the card's address (its form, decision 128) in a new tab; "Descartar" while the card is unpublished, "Eliminar"
  once it's published; and "Publicar", the soft blue pill, while it's the user's to publish. When the box is too
  narrow for both, the actions go above the kind.
- **Descartar and Eliminar are the same**: one tool, `delete_card`, and only the word changes. Both ask first in the
  app's modal, as "Eliminar tarjeta" does in the app ("se elimina con todas sus versiones"), and delete the card as
  it does (`Topic#soft_delete`). Pressing Publicar turns Descartar into Eliminar.
- **Only whoever may delete the card sees it** (`Topic#deletable_by?`): on someone else's published card there's only
  "Abrir en la app", as in the app only its creator gets "Eliminar tarjeta".
- **Only the user deletes, never Claude** (decision 86 stands): like `publish_card`, `delete_card` is for the view
  alone (hosts keep it from Claude) and takes a key that comes only in the view's structuredContent. The connector's
  instructions still say Claude can't delete cards and never calls it, and now that the user can, with Descartar or
  Eliminar on the card in the chat, or from the three dots in the app.
- **After it**, the form goes and one line stays in the box, "Descartada" or "Eliminada", and Claude is told the card
  is gone, so it doesn't read or edit it again.
- **The video on how to use Claude** shows the card the same way: the box is the card, with Abrir en la app,
  Descartar and Publicar on its kind's line, and pressing Publicar leaves "Publicada, ya la ven todos" in place of the
  last two. The voice is unchanged.

## 131. A file sent to the widget goes along with the card it offers, waiting in the card's field

> "El archivo adjuntado en el asistente de la empresa no viaja con el botón que abre la tarjeta; el asistente ofreció
> una tarjeta nueva en vez de la existente." (MAR-139)

- **The widget still only proposes** (decision 60). `offer_card` takes the names of the files uploaded in the
  conversation that belong on the card (`files`), and checks they were; the button carries them along with the
  instruction. Nothing is written until the user sends it from the card.
- **The same stored file, not a copy.** The button carries each file as a signed id (`offered_file`, valid for a
  day), so only a file the widget gave can come back; `topics#create` keeps their ids in the flash, as it does the
  instruction, and the form shows them waiting over the text as thumbnails, like files dropped there (decision 85),
  each with its ×. Sent, they go to the card's assistant like any file attached in the field, which puts them on the
  card with `attach_file` when the instruction says so. Like the instruction, a reload doesn't bring them back.
- **The existing card first.** The widget's prompt now says to look for a card already about the same subject, by
  its title and what it says, before offering a new one, and that a file is about what its name and contents say.
  That is a prompt, not code: it can still miss.
- **A file goes in a new document or picture part**, as `attach_file` always does, even when the card already has
  one. Joining it to an existing part was left for later.

## 132. Audios are a part of their own, one per part, playing on the card, WhatsApp's voice notes first

> "Necesito también que se puedan subir audios y se puedan reproducir desde las tarjetas. Agrega todos los formatos
> que puedas, de los más famosos o conocidos, pero sobre todo lo más importante es que funcione con los audios de
> WhatsApp, que son formato .opus."

- **"Audios", after "Videos"** in the types, with a sound wave for its icon. Like a picture or a video (decision 44),
  each file picked comes in as a part of its own (`Block::Audio`, `one_file`).
- **It plays where it is**: its name over the browser's own player, across the card, on the form and in the history.
  It is named after its file, as a document is, so a voice note says which one it is and the assistant and the
  card's peek have a name to go by.
- **Any audio is taken** (`audio/*`); the picker also names the usual extensions (.opus, .ogg, .mp3, .m4a, .aac,
  .wav, .flac), since a computer may not know a `.opus` is an audio. Every browser plays those.
- **The kind of a file comes from the file**, not from what the browser says of it, as Active Storage does: a
  browser may send `application/octet-stream`, or nothing, for a `.opus`, which would leave a voice note out. A
  WhatsApp voice note is Opus in an Ogg file, stored and served as it comes (`audio/ogg`), with no conversion:
  Chrome, Firefox and Safari play it. Tried in Chrome with real voice notes, one downloaded from WhatsApp Web and
  one shared from the phone (`docs/qa/uploaded-audios.md`).
- **The rest follows the other files**: Claude can put audios on a card through the connector (decision 123), the
  zip of "Descargar todo" takes them, and the CSV, a WhatsApp share and the assistant leave them out, as they do
  videos. The assistant can't listen to them.

## 133. The app goes on a phone as the page itself, installed from the avatar's menu

> "Quiero que se puede hacer todo lo que se puede hacer ahora" · "Dale, hacela instalable" · "25... que robo"

- **No app of its own.** A phone installs the page: an icon on the home screen that opens the app by itself, without
  the browser's bars. It's the same code, so it does all the app does, and every change shows there with nothing to
  update. A native app, or Hotwire Native, was left out: a second project to keep, and Google's sign-in doesn't
  work in a plain web view.
- **Not in Google's store.** It would be the same page in a package, behind a developer account that costs US$25
  once. Left out for the price: installing from Chrome is free and leaves the same icon.
- **"Descargar la app", in the avatar's menu**, after "Preguntas frecuentes" and before "Descargar todo", with a
  phone for its icon. It shows only on an Android phone, and only while its browser offers to install the app
  (`beforeinstallprompt`), which it stops doing once it's installed: so it's never there on a computer, nor inside
  the installed app. Pressing it opens Chrome's own dialog.
- **The offer is kept on the page's root.** The browser makes it once per page load, and Turbo changes pages without
  loading one: the `install` controller sits on `<html>`, which stays, and shows the item on whichever page has it.
  An offer is good for one dialog; the browser sends another when the dialog is turned down.
- **Without the item the app still installs**, from Chrome's own menu, since that only needs the manifest.
- **The manifest** (`app/views/pwa/manifest.json.erb`, served by Rails' own `rails/pwa#manifest`) needs no session:
  the browser asks for it without cookies, and it says only the app's name. Every page points to it, the sign-in
  page too.
- **The icon is the app's** (decision 84), in the two sizes Chrome asks for, 192 and 512px, from
  `app/assets/images` at digested addresses. The 512 is given as maskable too, as it was.
- **The colours are the app's**, where Rails had left red: the splash is the page's (`--bg`) and the phone's status
  bar the day sky's.
- **No service worker.** Chrome doesn't ask for one to install, and the app does nothing offline: without a
  connection it doesn't open, as the page doesn't.
- **Still open:** he asked for it without the videos and the like. Which things those are isn't decided, so the
  installed app hides nothing yet.
- Not tried on a phone yet: `docs/qa/install.md` holds the TODO.

## 134. What a phone shares goes to a card: a new one, or one the assistant recommends

> "Quiero que cuando se comparta un audio a algo (cómo un audio o texto de whatsapp), aparezca affari ferrari cómo
> opción. Y que cuando se mande a Affari ferrari ofrezca crear una tarjeta nueva o modificar una existente" · "No me
> interesa iphone" · "SIempre tiene que poder elegir crear una nueva, o recomendar 3 más (y repear)" · "Sí, que la
> transcripción quede guardada en la tarjeta. Todo me gustó. Implementalo."

- **The installed app is in Android's "Compartir" list.** The manifest (decision 133) declares a `share_target`:
  Chrome registers the installed app for it, and posts what's shared to `SharesController#create`. Android only,
  and only once the app is installed from Chrome; an iPhone has no such thing for a web app, and it was left out on
  purpose. No service worker is needed: the server takes the post.
- **It takes what the app does something with:** audios (WhatsApp's voice notes first), pictures, videos, PDFs,
  Word and text files, and plain text. Android has no separate link: it comes inside the text. Up to
  `Share::FILES` files at once. A spreadsheet or anything else isn't offered the app at all.
- **Receiving only keeps it.** That post comes from Chrome itself, not from one of the app's forms, so it has no
  CSRF token and the check is skipped for that one action. It needs the session's cookie, which Chrome sends, and
  does nothing but store a `Share` for that user and show it: nothing reaches a card until the user picks, on the
  app's own pages. It's taken with the session locked too, and the PIN is asked for on the next page, so nothing
  is lost for having been away twenty minutes. With no session it can't be kept for anyone: the sign-in page says
  to share it again.
- **A `Share` is what came, waiting:** its files and its text, its user's only, kept a day (`Share::KEPT`) and
  cleared when the next one comes. A file that goes on a card stays the same stored file, so clearing the share
  takes nothing from the card.
- **Its page asks "¿Dónde va esto?"**, with what came on top (an audio plays right there) and two ways: "Crear una
  tarjeta nueva" and "Sumarlo a una que ya existe". Under them, "Elegir yo la tarjeta", for who already knows.
- **"Sumarlo a una que ya existe" is the assistant's.** It transcribes the audio or the video, reads the rest
  (pictures and PDFs as they are, Word and text files as text) and recommends up to three cards, each with its
  kind, its company and one line of why; the first is marked "Más parecida". It looks in every company at once,
  among the cards that user sees: what's shared doesn't say which company it's about. It runs in a job
  (`Share::RecommendJob`) and the page is drawn again over the share's own stream, since transcribing takes
  seconds.
- **Under the recommendations there are always three ways out:** "Otras 3" (asked again, never repeating a card,
  until it finds none and says so), "Buscar" (every card by company, narrowed as it's typed, with no AI) and
  "Crear una tarjeta nueva".
- **Picking a card changes nothing yet.** It opens the card's form with the files and what to do with them
  already waiting in the assistant's field ("Sumá este audio y lo que dice."), as a file the widget offers does
  (decision 131): the user reads it, changes it if they want, and sends it. So it goes through the card's own
  assistant, with its undo, and the card is saved by the same rules as any edit.
- **A new card asks which company** when there's more than one, and opens that company's new card the same way
  ("Armá una tarjeta con…"). It starts as a draft, as every new card does.
- **The transcript is the file's, and it stays.** It's kept with the stored file (in the blob's metadata), so it
  follows the file to the card, through drafts and versions, and is asked for once. On the card it shows under the
  audio or the video, folded: "Lo que dice". It isn't edited: it's what was heard, and what matters from it is
  what the assistant writes on the card. The assistant reads it when it reads the card, the search does too, and
  it goes in the CSV download after the file's name (decision 62).
- **Transcribing is ElevenLabs' (`scribe_v3`)**, with the key the videos' voice already uses (`elevenlabs.api_key`),
  which needs the "Speech to Text" permission. Claude doesn't take audio. About US$0.20 an hour of audio, so a
  voice note costs a fraction of a cent, and there's **no monthly cap**. The audio leaves the app for that: the
  FAQ's privacy answer says so.
- **In the card's field, an audio that wasn't transcribed yet comes with a box, ticked:** "Transcribirlo, así el
  asistente sabe qué dice". Unticked, the audio still goes on the card, and the assistant has only its name.
- **When transcribing fails the share isn't lost.** The page says it couldn't and the two ways are still there;
  with a text or another file beside the audio, the assistant recommends by those. In the card's field the audio
  still goes on the card, without what it says.
- **The card's assistant now takes any file a share brings:** it puts an audio in an audio part, a video in a video
  part, and any other file in a documents part, and of a Word or text file it's told what it says. Attaching by
  hand in the field is still pictures and PDFs only.
- **Left out, though they were in the mock-up as ideas:** sending straight to the last card used, a tray to sort
  things later, a whole exported chat, a button back to WhatsApp, and transcribing the audios uploaded from the
  computer. None was asked for.
- Tried on Android's emulator with the app installed from Chrome (`docs/qa/share.md`).
## 135. A Christmas landscape, from December 8 to January 6

> "Creá un theme navideño. Este va a estar desde que lo publiquemos hasta el día de los reyes magos. Ponele mansa
> onda, nieve, Papá Noél, Renos, luces verdes y rojas, etc. Lo clásico. Esto va a suplantar los themes de los horarios
> [...] pero usá el de noche cómo base."

Asked for directly, so no options page.

- **It takes the place of the hours.** In the season the sky doesn't follow the sun (66, 68): `Sky#part` and
  `Sky#time_of_day` are "night" at any hour, so every page has the night's sky, stars and shooting stars, the home
  page its moon, and all that follows the night (the white question, the light greeting) follows it all day.
- **Until January 6, the day of the Three Kings, included.** It starts on December 8, the day the tree goes up in
  Argentina: my call, since "from when we publish it" is a date the code can't know, and it was published after the
  8th. With no year in the rule it comes back every December; taking it out is deleting `Sky#christmas?`.
- **The greeting is "¡Felices fiestas!"** all season (`Sky#greeting`), in place of the hour's: "¡Buenas noches!" at
  noon would be wrong, and one greeting holds from the 8th to Kings' day. My call.
- **A string of lights along the top of the window**, red and green, hanging in scallops, the reds and the greens
  glowing in turns.
- **Snow falls down the whole window**, 56 flakes, each at its own pace and swaying, with a faint blue halo so they
  show where the sky has faded into the page's pale colour.
- **Santa's sleigh crosses the sky** from left to right in 14 seconds, climbing and rocking: Santa with his sack of
  presents, three reindeer galloping in a line, the first with a glowing red nose, gold dust behind. Six seconds
  after a page loads, so everyone sees it, and then every 2 to 5 minutes (the landscape controller). It flies in the
  strip over the page's boxes: lower down the list hid it. Like the condor it's under the page, and its flight goes
  on from one page to the next.
- **On the Andes at the foot**: snow on the far range's peaks and along the near one's ridge, eight pines dusted with
  snow, a decorated one near the middle with red and gold lights and a star, and a snowman beside it. The tree and
  the snowman are near the middle because that is the part of the drawing a phone shows. They were not asked for by
  name: "etc. Lo clásico".
- **The home page's mountains have snow on every peak**; its moon is the night's.
- **Everything else in the landscape stays**: the condor, the hunt (69), the glider and the cars (87).
- **Only in the season is any of it in the page** (`shared/_christmas_sky`, `shared/_christmas_hills`).
- **"Reducir movimiento"** leaves the lights lit and the snow still, scattered over the window, and Santa doesn't fly.
  Found while checking it: with nothing moving, the sky had the day's colour at any hour (66), so the night's white
  question was lost on it. The sky now keeps the hour's first colour.
- **The introductory video's home page stays the day's** (71), and so does the phone's status bar colour (133).
- **The development panel (101) has "Navidad" among the sky's buttons**, which shows this year's Christmas Eve from
  any day, and then "Mandar a Papá Noel". In the season its hours all show Christmas, since each is a moment of today.
- **Not in the FAQ**, which says nothing of the sky.
- Seen in headless Chrome (Selenium, signed in with the development button), at 1440 px and at a phone's width, on
  the home page, a company's and the frequent questions.

## 136. The AI's field has a button that sends

> "No se pueden enviar mensajes desde el asistente de la app." / "El asistente no tiene botón de enviar y hoy solo se
> manda con el teclado."

- **An arrow after the microphone sends what's in the field**, in every place the field is (`shared/_ai_field`): the
  widget, the card's field, a proposal's, tidying up a company and the search over its cards. It's the form's own
  submit button, so each place sends it the way Enter already did.
- **Why**: many phones' keyboards only start a new line on Enter (or send it while composing, which the field skips),
  so on a phone there was no way to send.
- **Grey while the field is empty, the AI's gradient once there's text**, like the badge. It goes while the assistant
  works (the × takes its place where there is one) and while the microphone listens.
- **Enter still sends.** The FAQ's "Mandala con Enter" stays true; its demos still show the field without the arrow.

## Standing rules that came out of all this

- What orgnotes shows inside Claude looks and works as the app does, as close as it can, always (decision 124). > "Que
  sea lo más parecida a la app. Siempre". But around the card there's nothing but "Publicar" (decision 127).

- Everything is a company, its entries, and the sections (parts) inside an entry. No separate concepts like
  "people" or "sources" as things of their own: a person is a line in a People part, and where something came from,
  when it matters, is written in the entry itself. Users are the exception. Keep that simplicity.

- Light theme only.
- Friendly and informal, but quiet: when in doubt, calmer.
- No labelled fact grids, no formal section headings, as few borders and boxes as possible.
- No edit hints or helper text; inline buttons only.
- One modal for everything (`openModal`).
- Every new surface uses the company page's soft blue (`--h-*`, the same on every company) for its accent, except
  what is the AI's, which uses the AI's blue-violet-lilac (decision 23). Only a logo and a cover pick their own
  colour (decision 24).
- Design changes go through an options page on the real page first, unless the user asks for a direct change.
  Small direct asks (stack the cards, add a pencil) are just done.
- Options pages are never published (no snel, no hosting): local HTML, opened in Chrome.
- API settings that change how a request is handled (beta flags, thinking, fallbacks and the like) aren't changed
  to make an error go away, unless there's no other way, and never on the agent's own call: the developer has to
  agree to the change first. Fix what causes the error instead. > "No hay que cambiar configuraciones como esa a
  menos que no haya otra opción, y asegurarse de que el developer está de acuerdo en cambiarla; no puede ser una
  decisión del agente solamente."
