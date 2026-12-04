# The assistant's proposal for a card

The note under a card, the proposal beside the card, asking for changes, and Aceptar and Descartar
(decision 63). The tests stub Claude; this is what they can't see: a real proposal, what the page shows while the
assistant writes, and the note's ×.

Before: `anthropic.api_key` in the development credentials (a worktree needs `config/master.key`), `bin/dev` running,
signed in, Haiku picked on the slider. The development database holds the real companies: use a new card. When
another checkout's server also runs on `localhost`, open this one at `127.0.0.1:<port>`: cookies don't keep ports
apart, so the other app signs you out mid-flow and Proponer fails with a bad CSRF token.

TODO: try step 1 — would read "⋮ → Agregar tarjeta": the pill moved into the company's three dots.

1. In any organization, "+ Agregar tarjeta". Write a title and a paragraph that mixes several facts (a bank, an
   address, something to do), then ⋮ → "Guardar y ver completo".
   → Under the card, before "¿Una idea o algo que anda mal?", a note as wide as the card: "¿Querés que el asistente
   proponga mejoras generales?", a grey line on what it may do, Proponer and ×.
2. Press ×, then reload the page.
   → The note goes, and comes back with the page.
   Open a card taller than the window (one with a big picture).
   → The note floats at the window's foot; scrolled to the end, it rests under the card, above the footer.
3. Proponer.
   → A page with "Ahora" on the left and "Propuesta" on the right, the same card in both at first. While the
   assistant writes, a sheen crosses the proposal, the field shows a ×, the bar under it says the step it's on, and
   Descartar, Aceptar and Aceptar y editar are faded.
   → After a few seconds the proposal changes, and what changed has a pale lilac background. The left card doesn't
   change.
4. In "Pedile cambios a la propuesta", ask for something ("sacá la lista") and press Enter.
   → The proposal changes again. The left card stays the same.
5. "← <the card's title>" at the top.
   → The card as it was, with a note: "El asistente tiene una propuesta para esta tarjeta." and "Ver propuesta",
   which goes back to it.
6. Aceptar.
   → The card's page with the proposal in it, "Actualizada hoy", and the clock before Editar. The clock's history
   has the version from before, as one step.
7. Editar, change a word, and once "Guardado automáticamente" shows, leave with "← <organization>" (the form's draft
   stays). Another proposal from step 3, ask for a visible change ("ordená la lista"), then Aceptar y editar.
   → The form opens with the proposal's change in it, not the card from before.
   Add a line anywhere and wait for "Guardado automáticamente", then open the card.
   → The card has both the proposal's change and the new line.
   TODO: try steps 7 again — would change "Guardado automáticamente" to "Guardado", which now shows in the time's
   place for a moment.
8. Another proposal from step 3, then Descartar.
   → The card as it was, with the note offering a proposal again.
9. Delete the card (Editar, ⋮ → "Eliminar tarjeta").
