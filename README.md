# orgnotes

A private app to keep everything about a family's companies, with an AI assistant at its core. Rails 8.1 on
PostgreSQL, Hotwire with importmap. `CLAUDE.md` has the conventions, `docs/PLAN.md` the plan and
`docs/DECISIONS.md` every decision with its reasons.

## Running it

- `bin/setup`, then `bin/dev` (http://localhost:3000). `bin/ci` runs everything CI runs.
- Sign-in is Google only, for the emails in `config.x.allowed_emails` (`config/application.rb`). Until the Google
  client is in the credentials, development offers a developer sign-in for the allowed email.
- The real organizations load from the seed folder outside the repo: `bin/rails db:seed` reads
  `ORGNOTES_SEED_DIR` (default `~/Projects/personal/orgnotes-data/seed`), or
  `bin/rails "import:organizations[/path/to/seed]"`. Running it again adds only what's missing.

## Production

https://affariferrari.family, on an Oracle Cloud VM in São Paulo with Postgres 17 beside the app (decision 73).
Every merge to main deploys itself once CI passes: the `deploy` job in `.github/workflows/ci.yml` runs
`bin/kamal deploy` on an arm64 runner (decision 74). It needs two repository secrets, `RAILS_MASTER_KEY` and
`SSH_PRIVATE_KEY` (a key of its own in the server's `authorized_keys` for `ubuntu`). `bin/kamal deploy` from this
machine still works, with Docker running and SSH access to the server. `bin/kamal console` opens a Rails console there, `bin/kamal logs` follows the logs.

## Credentials

`bin/rails credentials:edit`:

```yaml
anthropic:
  api_key: sk-ant-…
google:
  client_id: ….apps.googleusercontent.com
  client_secret: …
```

`config/master.key` decrypts them and is never committed.

## Backups

`BackupJob` runs every night at 3am in production (Solid Queue): a `pg_dump` and the uploaded files, in
`ORGNOTES_BACKUP_DIR` (default `~/orgnotes-backups`), keeping the last 30. By hand: `bin/rails runner BackupJob.perform_now`.
