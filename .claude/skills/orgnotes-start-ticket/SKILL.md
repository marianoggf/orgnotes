---
name: orgnotes-start-ticket
description: Start work on an orgnotes Linear ticket (team MAR) in its own worktree and Herdr space, with a Claude agent (Opus, high effort, web search) that moves the ticket to In Progress, opens a draft PR right away with no description, links the PR to the ticket, and then does the work true to the ticket's core idea, leaving its own better ideas as proposals in the PR description. Only on the literal "/orgnotes-start-ticket MAR-<n>".
---

# orgnotes: start a ticket

Given a ticket id (`MAR-41`), set up a worktree and a Herdr space for it and
start an agent there that does the work. This session only sets things up; the
agent does the ticket.

## Steps

1. **Read the ticket** with `get_issue` (Linear MCP). Keep its `identifier`,
   `title`, `url` and `gitBranchName`. If it is Done or Canceled, stop and say so.
2. **Worktree.** Branch `gitBranchName`, folder
   `~/.herdr/worktrees/orgnotes/<gitBranchName with / turned into ->`, from
   the latest `origin/main`:

   ```sh
   git -C ~/Projects/personal/orgnotes fetch origin main
   git -C ~/Projects/personal/orgnotes worktree add -b <branch> <folder> origin/main
   ```

   If the branch or folder already exists, reuse it (`worktree add <folder> <branch>`,
   or nothing when the worktree is there) instead of failing.
3. **Herdr space** for the worktree, in the background, with the agent and its brief:

   ```sh
   herdr-app do space.new --name "<branch folder name>" --folder <folder> \
     --tab "<MAR-n> <short title>" \
     --argv '["/Users/mariano/.config/herdr-app/bin/claude-account","--model","claude-opus-5-5","--effort","high","--dangerously-skip-permissions"]' \
     --task "<brief>" --focus false
   ```

   Check the argument names with `herdr-app commands` if one is refused, and
   confirm with `herdr-app ls` that the space is there.
4. **Reply** in one line: the ticket linked, the space name, the worktree folder.

## The brief

Fill in the ticket's id, title and url:

```text
Trabajá en <MAR-n> (<title>): <url>. Leé el ticket completo (get_issue y list_comments) y CLAUDE.md antes de empezar.

Primero, antes de cualquier otra cosa:
1. Pasá el ticket a In Progress en Linear.
2. Hacé un commit vacío ("Start <MAR-n>"), push del branch, y abrí un PR en draft contra main con `gh pr create --draft`, título = el del ticket, descripción vacía (se completa después).
3. Asociá el PR al ticket en Linear (create_attachment con la URL del PR), si la integración de GitHub no lo hizo sola.

Después hacé el trabajo del ticket, fiel al núcleo de la idea: construí lo que el ticket pide, como lo pide. No lo achiques, no lo agrandes y no lo cambies por otra idea, aunque te parezca mejor. Las preguntas abiertas del ticket resolvelas con la opción más fiel a lo que pide y decí cuál elegiste. Si se te ocurren ideas mejores, alternativas, riesgos o cosas para tener en cuenta, no las implementes: anotalas en la descripción del PR, en una sección "Propuestas y cosas para pensar", para que Mariano decida.

Usá búsquedas en internet (WebSearch) cuando el ticket necesite investigar. Seguí las reglas de CLAUDE.md: bin/ci antes de cada commit, commit y push sin preguntar (sin force-push). No marques el PR como ready ni lo mergees.
```

## Not here

Do not file or edit the ticket's text (that is `/orgnotes-linear-backlog`), do
not do the ticket's work in this session, and do not switch the user's view to
the new space.
