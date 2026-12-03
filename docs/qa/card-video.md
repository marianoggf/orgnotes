# A card's video

"Hacer un video", a beta (decisions 87, 88 and 89). The tests stub Claude and Piper; this is what they can't see: a
real video made and played, the notice that follows the user from page to page, and both finding out by themselves
how a video ended.

Before: `anthropic.api_key` in the development credentials, Piper installed where `config.x.piper` says, `bin/dev`
started after that setting existed (a server from before has no Piper and every video fails at the voice), signed
in, Haiku picked on the slider. The development database holds the real companies: use a test card, and delete the
videos made here (`Topic::Animation`) when done.

1. Open a saved card, ⋮ → "Hacer un video".
   → A modal, "Un video de la tarjeta" with a Beta tag by the title, a line saying it's a test, "Instrucciones
   (opcional)" with five dots and "N de 5 este mes" beside it, Cancelar and "Hacer el video".
2. Write an instruction and press "Hacer el video".
   → Three dots and "Haciendo el video…", with "Podés cerrar esto y seguir con lo tuyo…" under it. In the
   bottom-left corner of the page, a notice: a ring that turns, "Haciendo el video…" and the card's name.
3. Close the modal and go to the company's page, then to the list of companies.
   → The notice is on each page. In under a minute, without touching anything, it comes in again as "Tu video está
   listo", with "Verlo" and a ×.
4. Press "Verlo".
   → The card opens with the modal open on the video: its cover with a play button, "Pedir un cambio" under it,
   Descartar and "Ponerlo en la tarjeta".
5. Play it.
   → The scenes come one after the other as the bar moves, with the voice and, under it, the music (after "Verlo"
   too, which is where the music once stayed silent).
6. Write a change in "Pedir un cambio", with something the card doesn't say (a nickname, said three times), and
   press "Cambiar el video". Leave the modal open.
   → Three dots, then the new video in its place, saying the nickname three times.
7. Press "Ponerlo en la tarjeta".
   → The card, with the video first, and no notice.
8. On another card make one more, and when the notice says it's ready press its ×.
   → The notice goes. ⋮ → "Hacer un video" still shows the video. Press Descartar: the modal asks again, with one
   dot less filled than before making it.
9. Start a second server whose Piper fails after a while: `PIPER_BIN=/path/to/a/script/that/sleeps/25/and/exits/1
   bin/rails server -p 3021`. On it, ask for a card's video; then open the first server's home page.
   → The notice says "Haciendo el video…" and, within a minute, "No se pudo grabar la voz" in red, with "Probar de
   nuevo" and "Ver qué pasó", though no news of it reached this server. Stop the second server and press "Probar de
   nuevo": the ring again, then "Tu video está listo".
10. Make videos until the dots say "0 de 5 este mes".
   → The modal still asks, with "Ya hiciste los 5 de este mes. Acá, en desarrollo, podés seguir haciendo.", and
   "Hacer el video" makes one more.
11. Stop the server and start it with a Piper that never answers: `PIPER_BIN=/path/to/a/script/that/sleeps bin/rails
   server`. Ask for a video and leave the modal open. In a console, make it nine minutes and fifty seconds old:
   `Topic::Animation.last.update_columns(created_at: 590.seconds.ago)`.
   → Within half a minute, without reloading, the dots give way to "El video tardó demasiado y se canceló. No gastó
   ninguno de los tuyos; probá de nuevo." over the instructions, and the dots of the month are as before asking.
   → A minute and a half after asking, the log says "Piper took more than 90 seconds", no `sleep` is left running,
   and the video is still failed.
