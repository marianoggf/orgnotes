# Feedback: from the thumbs to Linear

The thumbs under the card's field (decision 41), and a thumb down's issue in Linear's Triage, filed by App Feedback
in the user's name (decisions 49 to 51). The tests stub Claude and Linear; this is what they can't see.

Before: `anthropic.api_key`, `linear.client_id` and `linear.client_secret` in the development credentials, `bin/dev`
running, signed in. The development database holds the real companies: use a new card, never a real card's pencil (TODO: try with MAR-129, decision 128 — would say "never change a real
card": opening one now opens its form),
and save nothing.

1. In any organization, ⋮ → "Agregar tarjeta".
   → Under the field, from the start: "¿Te sirvió el asistente?" with a thumb up and a thumb down.
   Ask the assistant for something harmless ("agregá una lista con tres frutas") and wait for it to finish.
2. Press the thumb up.
   → It shows pressed, and a white card opens under it, its box focused, with "¿Qué te gustó?" as the placeholder,
   Cancelar and Enviar.
3. Press the thumb down.
   → The placeholder changes to "¿Qué esperabas que hiciera?". Typing a long text grows the box to about ten lines,
   then it scrolls. Esc closes the card and empties it.
4. Thumb up, write a comment, Enviar.
   → The card closes, both thumbs unpressed, and "¿Te sirvió el asistente?" becomes "Gracias, lo voy a tener en
   cuenta." until the page reloads.
   → `bin/rails runner 'pp Assistant::Feedback.last.slice(:id, :created_at, :vote, :comment, :issue_url)'` shows
   `up`, the comment and no `issue_url`. Nothing new in Linear.
5. Thumb down, write what went wrong, Enviar.
   → The same thanks. About five seconds later (Claude drafts it first), the same command shows `down` and an
   `issue_url`.
6. Open that URL.
   → In the orgnotes project of team MAR, in **Triage** (Accept, Decline, Mark as duplicate), not Backlog.
   → Activity: "<your name in the app> (via App Feedback) created", not Mariano's own account.
   → Labels: one of Bug, Feature or Polish, and AI.
   → A short title in Spanish about what the assistant did. The body, in bold paragraphs: Comentario (your words,
   quoted), Qué pasó, Qué debería haber hecho (borrador del caso de prueba), Lo que pidió (what you asked the
   assistant), then a rule and "Comentario <id> · <organization> · versión <commit> · <date>". Nothing from the card
   or the conversation beyond that.
7. Reload, thumb down with no comment, Enviar.
   → Another issue, its Comentario saying "(sin comentario)".

After: decline the test issues in Triage (they go to Canceled), and delete the card from its ⋮, "Eliminar tarjeta".
