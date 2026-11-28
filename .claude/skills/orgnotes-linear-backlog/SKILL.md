---
name: orgnotes-linear-backlog
description: >-
  Keep orgnotes' backlog in Linear: features, bugs, polish, tech debt, chores,
  questions, research, data, docs, performance and security, each issue with
  one Type label and one Area label, in the Backlog of orgnotes' Linear
  project (team MAR). "/orgnotes-linear-backlog <note>" files one.
  "/orgnotes-linear-backlog" alone or "list" shows the open ones (filter by
  type or area). "edit MAR-12 …" changes one, "drop MAR-12 <why>" cancels it.
  Also on plain asks in this repo like "anotá esto", "guardá este bug",
  "agregá al backlog" or "qué tengo pendiente". Before filing it checks the
  open issues for the same one and adds the note there instead of filing a
  duplicate. Otherwise it interprets the note against the repo, picks the
  labels, files it and replies with the link. It never builds anything.
---

# orgnotes Linear backlog

Everything to do later for orgnotes lives as an issue in Linear: team **Marian**
(`MAR`), project **orgnotes**
(https://linear.app/marianoggf/project/orgnotes-ee98d0ec7c54/overview), state
**Backlog**. Use the Linear MCP tools (`list_issues`, `get_issue`,
`save_issue`, `list_issue_labels`, `save_issue_label`); no GitHub issues, no
local file.

Mariano throws notes quickly, half-formed, often with a "TBD". Turn each one
into an issue worth reading later: interpret what he means, add the details he
would want thought about, label it, file it. Do not ask questions first; what
is still open goes into the issue as open questions. Then reply with the link.

## Labels

Two label groups in the MAR team. Every issue gets exactly one label from each.

**Type**: what kind of work it is.

| Label | For |
| ----- | --- |
| Feature | Something new the app can't do yet |
| Bug | Something that works wrong |
| Polish | UX, copy, small tweaks to what already exists |
| Tech Debt | Cleanups, refactors |
| Chore | Upgrades, CI, setup |
| Question | A product decision to make; ends in `docs/DECISIONS.md` |
| Research | Finding something out before deciding; ends in facts |
| Data | Seeds, imports, data fixes |
| Docs | README, PLAN, DECISIONS and other docs |
| Performance | Slow pages, heavy queries |
| Security | Brakeman findings, risks |

**Area**: what part of the app it touches.

| Label | For |
| ----- | --- |
| AI | The assistant, its prompts and tools |
| Topics | Topics (companies' entries) and their screens |
| Blocks | The blocks inside a topic |
| Auth | Google sign-in, access |
| Mobile | Phone layout and touch |
| Infra | Deploy, database, CI, backups |
| Navigation | Menus, layout, moving between screens |

When nothing fits an Area well, pick the closest and say so in the reply;
never invent a new label without his ask.

### Setting up the labels

Both groups and all their labels already exist as workspace labels (Linear only
lets a workspace label like `Bug` go into a workspace group). If one is ever
missing, create it with `save_issue_label`, no `teamId`, `parent` set to its
group.

The app files thumb-down issues with `Bug`, `Feature` and `Improvement` by id
(`config.x.feedback_linear`, decision 49). Never rename or delete those.
`Improvement` stays outside the groups; this skill doesn't use it.

## Modes

- **Add.** Any text that is not one of the words below.
- **List.** Nothing, `list`, `list <type or area>`, or a question about what is
  pending.
- **Edit.** `edit` plus the issue id or words from its title, and what changes.
- **Drop.** `drop` plus the issue, and an optional reason.

When the mode is unclear, list. When words match more than one issue, ask which
before changing anything.

## Add

### Look for duplicates first

List the project's open issues (`list_issues` with project orgnotes, every
state that is not done or canceled) and read the titles. Duplicates rarely
share words, so judge by what the issue is about, reading the body
(`get_issue`) of any that could be the same:

- **Same.** Do not file. Fold the note into the existing issue with
  `save_issue` (`id` plus the new `description`): add his new words as a second
  quote under the first, merge in only what is new, keep everything there.
  Widen the title only when the note adds something the title leaves out.
- **Related.** File the new one and name the related one in the reply.
- **Not sure.** Ask with `AskUserQuestion`, naming both. The one question
  allowed before filing.

### Read the context

Read enough to make the details fit the real app: `CLAUDE.md`,
`docs/DECISIONS.md`, `docs/PLAN.md`, and the code the note touches. Minutes,
not an investigation.

### Write the issue

`save_issue` with team `MAR`, project `orgnotes`, state `Backlog`, the Type and
Area labels, and:

- **Title.** What it is, in one clear line. Sharper than his words when they
  are loose, never grander.
- **Description**, in the language he used:
  1. **The ask, as he said it,** quoted, typos fixed and nothing else.
  2. **What it is.** Two to four lines. For a bug: what happens, what should
     happen, where. When his words allow more than one reading, pick the
     likeliest and name the other in the open questions.
  3. **Why**, when he gave a reason or the context makes it plain. Never
     invented.
  4. **Details to keep in mind.** Only what applies and what the reading backs,
     saying where in the repo each point comes from: what it touches as the app
     stands, what an earlier decision already rules ("decisión 22"), privacy,
     cost, dependencies.
  5. **Open questions.** Every "TBD" or "quizás" of his, and each choice left
     open, with options when they are clear.
- When it came from something concrete (a PR, a screen, a commit), one line
  linking it.
- No acceptance criteria, task list, implementation plan, file list or
  estimate.
- Priority only when he says how urgent it is ("nice to have" → Low, "urgente"
  → Urgent). Otherwise none.
- It goes out under his account: no mention of an AI or who wrote it.

### Reply

The issue linked, its labels, and one line on what was added:

```markdown
Anotado en [MAR-12](<url>) · Feature · Topics: Buscar dentro de las tarjetas. Sumé que la búsqueda ya existe en la lista (decisión 23) y dos preguntas abiertas.
```

Add `Relacionado con [MAR-7](<url>) (Buscador global).` when one turned up.
When folded into an existing issue: `Ya estaba en [MAR-6](<url>): … Le sumé tu nota y …`.

## List

`list_issues` for the project, open states only, filtered by the Type or Area
label when given. A table, oldest first, ids linked:

```markdown
| Issue | Título | Tipo | Área |
| ----- | ------ | ---- | ---- |
| [MAR-7](<url>) | Buscador global | Feature | Navigation |
```

An empty list is one line saying so.

## Edit, drop

Change only that issue, reply in one line with the id linked.

- **Edit:** `save_issue` with `id` and only what he asked to change (title,
  description, labels, priority).
- **Drop:** move it to the team's Canceled state, with a comment of his reason
  when he gave one (`save_comment`). Never a guessed reason.

## What not to do

- Do not widen the note or file extra issues he did not state.
- Do not ask questions before filing, except for a possible duplicate.
- Do not start building anything.
- Do not assign, add to a cycle or milestone, or touch other issues beyond
  folding a duplicate.
