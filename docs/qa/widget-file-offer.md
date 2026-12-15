# A file sent to the company's assistant, onto its card

The company's assistant (the widget) gets a PDF and offers the card it belongs on, with the file going along
(decision 131). The tests cover the button, the form and the message. This checklist covers what only the real
Claude does: which card it offers, and whether the card's assistant puts the file there.

Before: `bin/dev` running, signed in, Sonnet or Opus picked on the development panel, a company with a card about
some subject, and a real one-page PDF named after that subject (a stub PDF makes Claude fail: "Algo falló").

1. On the company's page, open the assistant and write: "Te mando una evaluación de la documentación que hizo el
   abogado, que no pude subir. Quiero que quede guardada en la tarjeta". Send it.
   → It asks for the PDF in a bubble, with "Subir PDF".
2. Upload the PDF.
   → It says what the PDF says and that the button takes it to the card. A single button,
   "Actualizar «<the card about that subject>»", and not "Crear tarjeta".
3. Press the button.
   → The card's form, with the instruction in the field ("Poné este documento en la tarjeta…") and the PDF waiting
   over it as a thumbnail with its name and a × (the hover title says "Quitar <name>").
4. Press Enter.
   → The assistant works, then the card has a Documentos part with the PDF, and the thumbnail is gone from the
   field.
5. Reload the form.
   → Neither the instruction nor the PDF comes back.
