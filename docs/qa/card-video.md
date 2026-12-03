# A card's video

"Hacer un video", a beta (decisions 87 and 88). The tests stub Claude and Piper; this is what they can't see: a real
video made and played, and the open modal finding out by itself that a video got stuck.

Before: `anthropic.api_key` in the development credentials, Piper installed where `config.x.piper` says, `bin/dev`
started after that setting existed (a server from before has no Piper and every video fails at the voice), signed
in, Haiku picked on the slider. The development database holds the real companies: put no video on a real card, and
delete the ones made here (`Topic::Animation`) when done, since each one that isn't failed is one of the month's five.

1. Open a saved card, ⋮ → "Hacer un video".
   → A modal, "Un video de la tarjeta" with a Beta tag by the title, a line saying it's a test, "Instrucciones
   (opcional)" with five dots and "N de 5 este mes" beside it, Cancelar and "Hacer el video".
2. Write an instruction and press "Hacer el video".
   → Three dots and "Haciendo el video…". In under a minute, without touching anything, the video takes their place:
   its cover with a play button, "Pedir un cambio" under it, Descartar and "Ponerlo en la tarjeta".
3. Play it.
   → The scenes come one after the other as the bar moves, with the voice and, under it, the music.
4. Press Descartar.
   → The modal asks again, with one dot less filled.
5. Stop the server and start it with a Piper that never answers: `PIPER_BIN=/path/to/a/script/that/sleeps bin/rails
   server`. Ask for a video and leave the modal open. In a console, make it nine minutes and fifty seconds old:
   `Topic::Animation.last.update_columns(created_at: 590.seconds.ago)`.
   → Within half a minute, without reloading, the dots give way to "El video tardó demasiado y se canceló. No gastó
   ninguno de los tuyos; probá de nuevo." over the instructions, and the dots of the month are as before asking.
   → A minute and a half after asking, the log says "Piper took more than 90 seconds", no `sleep` is left running,
   and the video is still failed.
