# Sharing to the app from a phone

What Android's "Compartir" sends to the installed app, and where it goes (decision 134). The tests cover every page
and what the assistant is told; only a phone shows that Android offers the app and that Chrome posts what's shared
with the session's cookie. Run on an Android phone or the emulator, with Chrome, signed in and with the app
installed (Chrome's menu → "Add to Home screen" → "Install", or "Descargar la app" in the avatar's menu).
Against a local server: `adb reverse tcp:3000 tcp:3000` and open `http://localhost:3000`.

1. In the Files app, keep a voice note pressed (a `.opus` in `Music/WhatsApp`) and tap Share. **Affari Ferrari**
   is in the list of apps, with its icon.
2. Tap it. The app opens by itself on "¿Dónde va esto?", with the audio's name and a player, "Crear una tarjeta
   nueva", "Sumarlo a una que ya existe" and "Elegir yo la tarjeta, sin esperar". Nothing was added to any card.
3. Tap "Sumarlo a una que ya existe". It says "Transcribiendo y buscando las tarjetas más parecidas…" over three
   grey cards, and in a few seconds, without reloading, up to three cards show, each with its kind, its company
   and why, the first marked "Más parecida". Under the audio, "Lo que dice" opens what it says.
4. Under them, side by side, "Otras 3" and "Buscar", and across, "Crear una tarjeta nueva". "Otras 3" brings
   different cards, and when there are none left it says so and shows all it recommended.
5. Tap a card. Its form opens with the audio waiting over the assistant's field and "Sumá este audio y lo que
   dice." written in it. The card hasn't changed.
6. Send it. The assistant adds the audio in a part of its own, with "Lo que dice" under it, and writes what
   matters from it.
7. Share a text from another app (select it → Share → Affari Ferrari). The page shows the text, and "Sumarlo a
   una que ya existe" says "Te recomiendo tres por lo que dice."
8. Tap "Crear una tarjeta nueva". With more than one company it asks "¿En qué empresa?"; picking one opens a new
   card with "Armá una tarjeta con esto que me mandaron." and the text waiting in the field.
9. "Elegir yo la tarjeta" lists every card by company; typing in "Buscar una tarjeta" narrows it to the ones with
   those words, and a company with none left goes away.
10. When ElevenLabs can't transcribe (its key without the "Speech to Text" permission, or no connection), step 3
    ends on "No pude transcribir el audio. Elegí vos la tarjeta, o probá de nuevo en un rato.", with the two ways
    still there.

TODO: try on production with a real phone and a voice note shared from WhatsApp itself — would confirm that
WhatsApp's own share lists the app and sends the note as a file the app takes, and that ElevenLabs transcribes
it there once the key has the "Speech to Text" permission.
