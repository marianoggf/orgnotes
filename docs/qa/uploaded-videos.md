# Uploaded videos

A card's Videos part, the files a user uploads (not the narrated video, which is `card-video.md`). The tests see the
`<video>` tag; only the browser shows whether it plays. A video reached by moving inside the app, without reloading
the page, once stayed a grey box with "Unable to play media" until F5 (MAR-80).

Before: signed in, a card with a Videos part that holds at least one video (in the development data, "El campo El
Principio" in Crisnama SAS).

1. Open the company's page, then tap the card in its list.
   → Each video shows its first frame and its controls, with its length; it plays.
2. Press "Editar", then "Guardar y ver completo".
   → In the editor and back on the card, each video shows its first frame and plays.

TODO: try step 2 with Editar in the three dots (decision 119) — would change "Press Editar" to "Press ⋮ → Editar, or the pencil in the card's corner".
