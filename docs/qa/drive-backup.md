# A copy of the backup in your own Google Drive

Turning the weekly copy on and off from Configuración (decision 91), with a real Google account and a real Drive.
The tests fake every answer from Google; this is Google's own pages, the file that lands in the Drive, and what the
card says each time.

Before: `bin/dev` started after the branch was checked out (the `google_drive` provider is read at boot: a server
started earlier answers "No route matches [POST] /auth/google_drive"), signed in with the development button as a
Google account that is a test user of the Google Cloud project, and the redirect URI of the port in use
(`http://localhost:<port>/auth/google_drive/callback`) on the project's OAuth client. Run the console lines with
`ORGNOTES_BACKUP_DIR` set to an empty scratch folder, so nothing touches `~/orgnotes-backups`.

1. Open Configuración from the avatar menu.
   → Under who you are, the card "Una copia de todo en tu Google Drive": what you would get, a grey line saying it
   isn't a document to read, and "Activar" with Google's logo.
2. Activar, and on Google's pages: Continue on "Google hasn't verified this app", Continue on signing back in.
   → "orgnotes wants additional access to your Google Account", asking only to "See, edit, create, and delete only
   the specific Google Drive files you use with this app".
3. Continue.
   → Back on Configuración: "Activada. Cada domingo te llega…", "La primera llega el domingo.", "Desactivar", and
   the green toast "Listo, la copia semanal está activada".
4. In `bin/rails console`: `Backup.create`, then `DriveBackupJob.perform_now`. Reload Configuración.
   → After a quarter of a minute or so, "La última llegó el <today>." In the Drive of that account, at its root,
   one file "Affari Ferrari, copia de seguridad del <today>.tar", about as big as the backup folder.
5. `DriveBackupJob.perform_now` again, and look at the Drive.
   → Still one file, a new one: the earlier one is gone, not in the trash.
6. In the console, `Backup.latest.archive(Pathname("/tmp/check.tar"))`, `tar -xf` it into an empty folder, and
   restore it as in steps 2 to 5 of `restore.md`.
   → `database.dump` and `storage/` inside; `pg_restore` gives no errors and as many cards as the app has. The
   file in the Drive is the same size, byte for byte, as `/tmp/check.tar`.
7. Take the permission away at Google, from the console:
   `Net::HTTP.post_form(URI("https://oauth2.googleapis.com/revoke"), token: DriveBackup.first.refresh_token)`.
   Then `DriveBackupJob.perform_now`, and reload Configuración.
   → In red: "La del <today> no llegó. Puede que le hayas sacado el permiso en Google o que tu Drive esté lleno.
   Desactivala y volvé a activarla."
8. Desactivar.
   → The card offers "Activar" again, with the toast "Desactivada. La copia que ya está en tu Drive queda ahí".
   The file is still in the Drive.
9. Activar again. This time Google shows the Drive permission as a box that isn't ticked: leave it so and Continue.
   → Back on Configuración, still off, in red: "No se activó. En la página de Google hace falta tildar el permiso
   para tu Drive."
10. Activar once more, tick the box, Continue; then Desactivar.
    → On, then off. orgnotes is no longer under Third-party apps in the Google account, and the next sign-in with
    Google asks for its consent again.
11. Delete the test file from the Drive and the scratch backup folder: they hold whatever the development
    database had.

TODO: try Cancel on Google's page against production — would add a step saying it comes back to Configuración with
the card still off. In development OmniAuth raises instead ("access_denied" on Rails' error page), for sign-in too.

TODO: try downloading the `.tar` from Drive's own page and restoring that file — would change step 6 to restore the
downloaded file. It was checked through Drive's API instead: same MD5 as the local archive.
