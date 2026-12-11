# The assistant's proposal for a card

The proposal beside the card, asking for changes, and Aceptar and Descartar (decision 63), asked for from the card's
⋮ (decision 128). The tests stub Claude; this is what they can't see: a real proposal, what the page shows while the
assistant writes, and the modal before it.

Before: `anthropic.api_key` in the development credentials (a worktree needs `config/master.key`), `bin/dev` running,
signed in, Haiku picked on the slider, and in Configuración the switch "Propuestas del asistente" on (it starts off,
decision 125: off, none of this shows). Turn it off again at the end. The development database holds the real companies: use a new card. When
another checkout's server also runs on `localhost`, open this one at `127.0.0.1:<port>`: cookies don't keep ports
apart, so the other app signs you out mid-flow and Proponer fails with a bad CSRF token.

1. In any organization, ⋮ → "Agregar tarjeta". Write a title and a paragraph that mixes several facts (a bank, an
   address, something to do).
   → No note under the card (decision 128): the assistant's proposals are asked for from the card's ⋮, which has
   "Proponer mejoras".
2. ⋮ → "Proponer mejoras".
   → A modal, "Proponer mejoras", with "¿Querés que el asistente proponga mejoras generales?" and a grey line on
   what it may do, Cancelar and Proponer. Cancelar closes it and nothing is asked.
3. ⋮ → "Proponer mejoras", then Proponer in the modal.
   → A page with "Ahora" on the left and "Propuesta" on the right, the same card in both at first. While the
   assistant writes, a sheen crosses the proposal, the field shows a ×, the bar under it says the step it's on, and
   Descartar, Aceptar and Aceptar y editar are faded.
   → After a few seconds the proposal changes, and what changed has a pale lilac background, or a bubble says why
   nothing needs changing. The left card doesn't change.
4. In "Pedile cambios a la propuesta", ask for something ("agregá peras a la lista") and press Enter.
   → The proposal changes again. The left card stays the same.
5. "← <the card's title>" at the top.
   → The card's form as it was; its ⋮ has "Ver la propuesta" in place of "Proponer mejoras", which goes back to it.
6. Aceptar.
   → The card's form with the proposal in it, and the clock before the three dots. The clock's history has the
   version from before, as one step.
7. Change a word in the form and wait for "Guardado" in the time's place. Another proposal from step 3, ask for a
   visible change ("ordená la lista"), then Aceptar y editar.
   → The form opens with the proposal's change in it and your word kept.
   Add a line anywhere and wait for "Guardado", then open the card again from the company's page.
   → It has both the proposal's change and the new line.
8. Another proposal from step 3, then Descartar.
   → The card's form as it was, and ⋮ offers "Proponer mejoras" again.
9. Delete the card (⋮ → "Eliminar tarjeta").
