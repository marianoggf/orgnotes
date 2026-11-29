---
name: orgnotes-start-ticket
description: Take an orgnotes Linear ticket from Todo through implementation and a draft PR. The invoking agent does the work. Use only for team MAR issues in the orgnotes repository.
---

# Start an orgnotes ticket

The agent that invoked this skill owns the task and does the work directly. Do not hard-code Claude or Codex, spawn a second agent, or leave implementation to another session. Reuse the current worktree when it is already on this ticket's branch; otherwise create or reuse the ticket branch and worktree with the same agent.

## Workflow

1. Read the full issue and its comments from Mariano's personal Linear `marianoggf` workspace, not Smile. Use the connected Linear tool or, when none is available, the user's Chrome profile and the orgnotes project in `marianoggf`. Never silently change accounts. Record the exact identifier, title, URL, branch, status, and requirements. Stop if the issue is Done or Canceled.
2. Read `CLAUDE.md`, `docs/DECISIONS.md`, the pull request template, and relevant code before changing anything.
3. Use the issue's branch from the latest `origin/main`. Reuse the current worktree if it is already the right branch; do not work on `main` or another ticket's branch.
4. Move the issue to In Progress. Create a draft PR against `main` with a complete body copied from and filled according to `.github/pull_request_template.md`; never create an empty or ticket-only description. Attach the PR to the Linear issue if GitHub has not done so.
5. Implement the issue faithfully. Choose the narrowest answer to open questions that fits the ticket and state the choice. Put unimplemented alternatives or risks in the PR body under `Propuestas y cosas para pensar`.
6. Before each commit, run the repository's required checks. Update the PR body to keep every required template section accurate. Keep the PR in draft; do not merge it.

In orgnotes, backlog ideas and user feedback go to Linear through `.claude/skills/orgnotes-linear-backlog`. Never create or edit GitHub issues.
