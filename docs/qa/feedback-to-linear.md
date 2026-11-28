# Feedback: from the thumbs to Linear

The thumbs under the card's field (decision 41), and a thumb down's issue in Linear's Triage, filed by App Feedback
in the user's name (decisions 49 to 51). The tests stub Claude and Linear; this is what they can't see.

Before: `anthropic.api_key`, `linear.client_id` and `linear.client_secret` in the development credentials, `bin/dev`
running, signed in.

1. Open a card's pencil, ask the assistant for a change and wait for it to finish.
   → Under the field: "¿Te sirvió el asistente?" with a thumb up and a thumb down.
2. Press the thumb up.
   → A white card opens under it, its box focused, with "¿Qué te gustó?" as the placeholder.
3. Press the thumb down.
   → The placeholder changes to "¿Qué esperabas que hiciera?". Typing a long text grows the box to about ten lines,
   then it scrolls. Esc closes the card and empties it.
4. Thumb up, write a comment, Enviar.
   → The form comes back empty, saying "Gracias, lo voy a tener en cuenta."
   → `bin/rails runner 'pp Assistant::Feedback.last.slice(:vote, :comment, :issue_url)'` shows `up`, the comment
   and no `issue_url`. Nothing new in Linear.
5. Thumb down, write what went wrong, Enviar.
   → The same thanks. A few seconds later (Claude drafts it first), the same command shows `down` and an
   `issue_url`.
6. Open that URL.
   → In the orgnotes project of team MAR, in **Triage**, not Backlog.
   → Created by "<your Google name> (via App Feedback)", not by Mariano.
   → Labels: one of Bug, Feature or Polish, and AI.
   → A short title in Spanish about what the assistant did. The body has Comentario (your words), Qué pasó, Qué
   debería haber hecho, Lo que pidió, and a footer with the feedback's id, the organization, the version and the
   date. Nothing from the card or the conversation beyond that.
7. Thumb down with no comment, Enviar.
   → Another issue, its Comentario saying "(sin comentario)".

After: decline the test issues in Triage.
