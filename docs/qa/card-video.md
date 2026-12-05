# A card's video

TODO: try steps 1, 4 and 10 with MAR-92 — would drop the dots, "N de 5 créditos este mes", "Cada video que pedís
gasta 1 crédito." and "Cada cambio hace otro video…" from them, and make step 10 "until the month's 10 are used",
with the modal then showing only "Llegaste a los 10 créditos de este mes…", and add the "Esto no es gratis." banner
before the field in steps 1 and 4.

"Hacer un video", a beta (decisions 92 to 96). The tests stub Claude, Piper and Linear; this is what they can't see:
a real video made and played, at its one size, the notice that follows the user from page to page, both finding out
by themselves how a video ended, and a note about a video reaching Linear.

Before: `anthropic.api_key` in the development credentials, Piper installed where `config.x.piper` says, `bin/dev`
started after that setting existed (a server from before has no Piper and every video fails at the voice), signed
in, Haiku picked on the slider. The development database holds the real companies: use a test card, and delete the
videos made here (`Topic::Animation`) when done.

1. Open a saved card, ⋮ → "Hacer un video".
   → A modal, "Un video de la tarjeta" with a Beta tag by the title. It says "Claude resume esta tarjeta en un video
   corto, con una voz que lo cuenta y música." with Claude's mark by "Claude", "Lo ves antes de ponerlo en la
   tarjeta. Una vez ahí, al editarla lo movés adonde quieras." and, last, a Beta tag with "Qué tener en cuenta",
   closed; pressing it opens five points under it, the first that the voice is free and can become a paid one; then
   "Instrucciones (opcional)" with five dots and "N de 5 créditos este mes" beside it, "Cada video que pedís gasta 1
   crédito." between it and the field, Cancelar and "Hacer el video".
2. Write an instruction and press "Hacer el video".
   → Three dots and "Haciendo el video…", with "Podés cerrar esto y seguir con lo tuyo: abajo, en cualquier página,
   la app te avisa cuando esté." under it. In the bottom-left corner of the page, a notice: a ring that turns,
   "Haciendo el video…" and the card's name.
3. Close the modal and go to the company's page, then to the list of companies.
   → The notice is on each page. In under a minute, without touching anything, it comes in again as "Tu video está
   listo", with "Verlo" and a ×.
4. Press "Verlo".
   → The card opens with the modal open on the video: its cover with a play button, "Pedir un cambio" under it
   with "Cada cambio hace otro video y gasta 1 crédito: te quedan N de 5 este mes." before its field, the line "¿El video salió raro, o se te ocurre cómo mejorarlo? Contale a Mariano", Descartar and "Ponerlo en la
   tarjeta".
5. Play it.
   → The scenes come one after the other as the bar moves, with the voice and, under it, the music (after "Verlo"
   too, which is where the music once stayed silent). The picture is the same size on every scene, 640 by 360 where
   there's room, and a photo of the card shows whole. The first scene says it's the summary of the card; the last
   one only thanks for watching. No subtitles. Press CC at the end of the bar: low over each scene, white on a dark
   band the scene shows through, a subtitle with what the voice is saying, two lines at most, changing as it goes,
   and the video keeps playing, with an "Aa" after CC that looks like the subtitle. Press it again and again: the
   subtitle and the "Aa" go through white on a grey band, white on a lighter dark band, white outlined in black, white
   alone, black on white, black outlined in white, black alone, white on a darker band, and back to how they started.
   Press CC again: the subtitles and the "Aa" go.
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
10. Make videos until the dots say "0 de 5 créditos este mes".
   → The modal still asks, with "Cada video que pedís gasta 1 crédito." and no "Llegaste a los 5 créditos…", and
   "Hacer el video" makes one more. A change of a video says "te quedan 0 de 5 este mes" and still has "Cambiar el
   video".
11. Stop the server and start it with a Piper that never answers: `PIPER_BIN=/path/to/a/script/that/sleeps bin/rails
   server`. Ask for a video and leave the modal open. In a console, make it nine minutes and fifty seconds old:
   `Topic::Animation.last.update_columns(created_at: 590.seconds.ago)`.
   → Within half a minute, without reloading, the dots give way to "El video tardó demasiado y se canceló. No gastó
   ninguno de los tuyos; probá de nuevo." over the instructions, and the dots of the month are as before asking.
   → A minute and a half after asking, the log says "Piper took more than 90 seconds", no `sleep` is left running,
   and the video is still failed.
12. On a card that has its video, ⋮ → "Hacer un video". Write in "Pedir un cambio" and press "Cambiar el video"; when
   the new one is there, press "Reemplazar el de la tarjeta".
   → The modal opens on the card's video, with "Pedir un cambio" under it and "Eliminarlo y hacer uno nuevo" at the
   foot. The change is seen first, with "Si lo ponés en la tarjeta, reemplaza al video que ya tiene, en el mismo
   lugar." Then the card has one video, the new one, where the old one was.
13. On that card again, ⋮ → "Hacer un video" → "Eliminarlo y hacer uno nuevo".
   → A second modal over the first, "Eliminar el video", with Cancelar and Eliminar. Eliminar closes it: the card
   under the modal has lost its video, and the modal asks as in step 1.
14. With Linear's credentials in development, on a card with its video: ⋮ → "Hacer un video" → "Contale a Mariano",
   write a note saying it's a test and press Enviar.
   → The line turns into "🙌 ¡Gracias! Le llegó a Mariano." In Linear's Triage a new issue has the note, the card's
   address with its id, "El video: el que la tarjeta ya tiene", "La voz:" with a WAV that plays, and the script
   folded under "El guion del video". Close the issue.
15. On a test card whose documents have a made-up PDF and a made-up Word file, each saying something the card
   doesn't: ⋮ → "Hacer un video" → "Hacer el video", with no instructions, and play it.
   → The video tells something only the PDF says and something only the Word file says (decision 96).
