# orgnotes

A private app to keep everything about a family's companies, with an AI assistant at its core. An organization has
topics; a topic is a title plus an ordered list of blocks (text, list, todo, people, event, link, number, place,
picture, video, document).

`docs/DECISIONS.md` records every product and design decision with the reasons; read it before changing behaviour,
and add to it when a decision is made. `docs/PLAN.md` is the build plan. The HTML prototype the app comes from is at
`~/Projects/personal/orgnotes-data/prototype/index.html`: its look, wording and behaviour are the reference for the
screens.

## Conventions

- Plain Rails 8, the way the framework ships. Known patterns only; nothing invented to save a file.
- Logic lives in the models. Plain Ruby classes go in `app/models` too, namespaced with the models they serve.
  No `app/services`, no extra layers.
- Controllers are REST resources and stay thin. A custom verb becomes a resource or an `update`.
- Nothing is added before the feature that needs it, and no abstraction with a single use.
- As few gems as possible: what Rails ships, plus `pg`, `anthropic`, `bcrypt` (the PIN),
  `omniauth-google-oauth2` and `omniauth-rails_csrf_protection`. Ask before adding another.
- Everything in the code is in English: names, comments, commits, the project's name. Only what the user sees is
  Spanish, and it lives in `config/locales/es.yml`, never hard-coded in views.
- Hotwire (Turbo + Stimulus) with importmap. No Node, no build step.
- Minitest with fixtures. Every model and controller change comes with its tests.
- Pull request descriptions follow `.github/pull_request_template.md` (decision 22). Use the template for both
  creation and updates; project hooks reject incomplete `gh pr create` and body-changing `gh pr edit` commands, and
  the PR description check catches changes made outside the CLI hooks.
- Orgnotes ideas and feedback go to Mariano's personal Linear workspace (`marianoggf`), never GitHub issues. Use
  `.claude/skills/orgnotes-linear-backlog`; the global `feature-idea` skill routes this repo there too.
- `docs/qa/` holds the paths to try by hand, one checklist per flow: numbered steps, each with what should be seen.
  A change that makes one wrong fixes it in the same commit. Add a step or a checklist only for what the tests
  can't reach (a real outside service, what the browser shows) or for a bug that got past them, never for every
  change: each has to stay short enough to actually run (decision 52).
- **No checklist in `docs/qa/` is changed or created without first running that flow in Chrome** (Claude in Chrome,
  against the app running from the checkout). When it can't be run then, the only change allowed is a line
  `TODO: try … — would …` in the checklist, saying what to try and what it would change, add or remove. When
  `/merge-and-close` runs, before merging, tell the user about every such TODO (`grep -rn TODO docs/qa`), marking
  the ones this branch added, and ask whether to merge anyway. When the branch added any, the question's first
  option is to address them now: run each of those flows in Chrome, fix its checklist in place of the TODO (or say
  why it still can't be run), commit with `bin/ci` passing, and then go on with the merge.
- The FAQ (`/faq`, `faqs.show` in `config/locales/es.yml`) tells the users how the app works and what it promises.
  A change to what users see or to what the FAQ promises (security, backups, the assistant, search, undo) updates
  the FAQ answer it makes wrong or incomplete, in the same branch, unless the branch already did. When
  `/merge-and-close` runs, before merging, take a short look: read the question titles in `faqs.show.questions`
  against `git diff --stat origin/main...HEAD`, and only open an answer whose topic the diff touches. Fix what
  it now gets wrong, or say in one line that nothing needed changing.
- The introductory video on the FAQ's welcome (`IntroVideo`, decision 71) follows the app. Most of its scenes are the
  questions' own demos, so a change to a demo changes the video. Each demo follows the voice through
  `IntroVideo::CUES`, in the percents its keyframes count in: a change to those keyframes changes its percents
  there too. A change that makes what
  its voice says wrong or incomplete (`faqs.show.video.scenes` in `config/locales/es.yml`) fixes the sentence in the
  same branch and records the voice again with `bin/rails intro_video:record` (it uses `elevenlabs.api_key` in the
  credentials, and ffmpeg to put the music under the voice), committing the new `lib/intro_video/voice.mp3`,
  `app/assets/audio/intro_video.mp3` and `config/intro_video.json`. A change to the music or its volume
  (`lib/intro_video/music.mp3`, `IntroVideo::MUSIC_VOLUME`) needs only `bin/rails intro_video:mix`. The tests fail
  while the recording and the locale differ, or when a scene hangs a move on a word it no longer says. The question
  about Claude has two videos built the same way (decision 83), `claude_install` and `claude_use`: their voice is
  `faqs.show.questions.claude.{install,use}.scenes`, recorded with `bin/rails intro_video:record[claude_install]`
  (or `[claude_use]`) and mixed with `intro_video:mix[name]`, and their scenes are in `app/views/faqs/claude_video`. When
  `/merge-and-close` runs, before merging, read `faqs.show.video.scenes` against the diff as the FAQ is read.
- The CSV download of a company (decision 62) follows the database. A change to organizations, topics, kinds or
  blocks (a new block type, a new or renamed key in a block's `content`) updates the CSV's columns or how that block
  turns into text, and its tests, in the same branch, so the download never drops or garbles data. A block type
  that holds files also goes into the zip (decision 91).
- `bin/ci` must pass before a commit: RuboCop (omakase), Brakeman, bundler-audit, tests, seeds.
- Once `bin/ci` passes, commit and push without asking, on any branch (plain pushes, no force-push or rebase).
  Opening, merging or closing a pull request still needs an explicit ask.
- Real company data never goes in the repo. It is loaded from a folder outside it (see `docs/PLAN.md`).
- That folder, `~/Projects/personal/orgnotes-data`, is not under git. Its only copy elsewhere is a zip in the
  `orgnotes-data` folder of the user's personal Google Drive (`orgnotes-data-<date>.zip`, one per change). After
  changing the folder, upload a new zip there yourself: zip the folder into `tmp/` of the checkout, open the
  Drive folder in Chrome with the chrome-devtools MCP (the Google Drive connector is the work account, not the
  personal one), check the account is the personal one, and use New → File upload. Wait until Drive says the
  upload is complete, then delete the local zip.
- Secrets (the Claude key, the Google OAuth client) live in Rails credentials, never in code or `.env`.

## Commands

- `bin/setup`: install and prepare the database. `bin/dev`: run the app.
- `bin/ci`: everything CI runs. `bin/rails test`: the tests alone.
