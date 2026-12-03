# The PIN, and the lock after 20 minutes

The PIN after Google and the lock after 20 minutes without use (decision 77). The tests cover the server; this is
what the browser shows: the four boxes, the two steps, and the page opening itself again when the session locks.

Before: `bin/dev` running, signed out, and a user with no PIN yet (in `bin/rails console`:
`User.find_by(email: "…").forget_pin`). Use a made-up PIN in development, and erase it again at the end.

1. Sign in with Google (the development button asks for no PIN, decision 88).
   → "Hola, <first name>", "Antes de empezar, elegí un PIN.", three numbered points, four empty boxes with
   the first one outlined, and Seguir greyed out.
2. Type a letter, then four numbers.
   → The letter doesn't go in. Each number puts a dot in the next box; with four, Seguir turns blue.
3. Press Enter.
   → "Repetí tu PIN" under a lock, the boxes empty and focused, Entrar greyed out.
4. Type four different numbers and Enter.
   → Back on the first step, in red: "No coincidían. Elegí tu PIN de nuevo."
5. Choose it again, repeat it right, Entrar.
   → The home page, with the green toast "Listo, tu PIN quedó guardado" at the foot.
6. Open a company. In the console, age the session:
   `Session.order(:updated_at).last.update_columns(last_active_at: 21.minutes.ago)`. Switch to another tab and back.
   → The page opens itself again on "Poné tu PIN", under a lock, with "¿Te lo olvidaste?…" and Cerrar sesión.
7. Type a wrong PIN.
   → "Ese no es tu PIN. Te quedan 4 intentos.", the boxes empty again.
8. Type the right one.
   → Back on the company from step 6.
