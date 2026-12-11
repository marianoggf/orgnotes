# Two people on the same card at once

Everyone with a card open edits it together (decision 129). The tests cover what the server sends; this is what the
browsers show, which only two real tabs signed in as two people can reach.

Before: `bin/dev` running from the checkout, and two users. Sign in as one at `localhost:<port>` and as the other
at `127.0.0.1:<port>` (cookies don't keep ports apart, but they do keep hosts apart). The development button signs in
as Mariano: for the other, change the `email` and `name` of its form in the console before pressing it.

1. Open the same published card in both tabs.
   → Each one shows the other's avatar, small, just before "Guardada …" in the top row. Not its own.
2. In tab B, write in a text part.
   → In tab A that part goes grey and can't be clicked, with "Escribiendo: <B's name>" in a pill over its top right
   corner. Half a second after B stops, what B wrote shows up in A, and a few seconds later the part opens again.
   B's cursor stays where it was.
3. In tab A, change the title.
   → The same in B: the title greys out with A's name, then shows A's title.
4. In tab B, press Deshacer.
   → A's title goes back in both tabs, though B didn't write it.
5. In tab B, go back to the company with "← <company>".
   → B's avatar leaves A's top row within a couple of seconds.
