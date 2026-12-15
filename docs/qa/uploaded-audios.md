# Uploaded audios

A card's Audios part (decision 132). The tests see the `<audio>` tag and that a `.opus` sent without its kind is
taken; only the browser shows whether a real WhatsApp voice note plays.

Before: signed in, on a card's form, with a voice note from WhatsApp on the computer: downloaded from WhatsApp Web
(the voice note's menu → Descargar or Download, "WhatsApp Audio … .opus") or shared from the phone (`PTT-….opus`).

1. Tap the + between parts, then Audios, and pick the voice note.
   → It comes in as its own part: a wave icon with the file's name, and under it the browser's player with the
   voice note's length. It plays, and the bar can be dragged to any point.
2. Reload the page, and publish the card.
   → The audio is still there, with its name and length, and it plays.
