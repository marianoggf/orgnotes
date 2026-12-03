# Restoring the app from R2

The copy in Cloudflare R2 (decision 87) brought back into a database and a files folder, and the app opened on it.
The tests cover the upload and the download against a folder; this is the real bucket, and what the app shows. Run
it on a laptop with the checkout and `config/master.key` (or the credentials' passwords from the password manager).

Before: `rclone` installed (`brew install rclone`), and at least one night uploaded by production.

1. `bin/rails "backup:download[/tmp/restore]"` (or `[/tmp/restore,2026-12-01-030000]` for an earlier night).
   → "Downloaded into /tmp/restore: database.dump and storage/", after half a minute or so. The folder has
   `database.dump` and a `storage/` with the uploaded files in two-letter folders.
2. `createdb orgnotes_restore && pg_restore --no-owner -d orgnotes_restore /tmp/restore/database.dump`
   → No errors. `psql -d orgnotes_restore -c "select count(*) from topics"` gives as many cards as the app had.
3. `DATABASE_URL=postgres:///orgnotes_restore ORGNOTES_STORAGE_DIR=/tmp/restore/storage bin/rails server -p 3007
   -P tmp/pids/restore.pid`, and open http://localhost:3007 in a separate Chrome profile or window (localhost
   cookies are shared across ports).
   → The sign-in page. With the development button and a PIN (the restored users keep theirs; clear one with
   `forget_pin` in a console on the same `DATABASE_URL`), the home page lists the companies with their logos.
4. Open a card that has pictures.
   → Its text and every picture show, as in production.
5. Stop the server, `dropdb orgnotes_restore`, and delete `/tmp/restore`: it holds the family's real data.

TODO: try restoring on a new VM (`pg_restore` into the `db` accessory, the files into the `orgnotes_storage` volume,
then deploy) — would add the steps for losing the server, which this checklist doesn't cover yet.
