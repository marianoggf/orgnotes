---
name: affari-ferrari-local
description: "Note something down in Affari Ferrari (local), the copy running on the developer's machine, or look something up there, through its local connector. Use when the user invokes /affari-ferrari-local, or says \"Affari Ferrari local\"."
---

# Affari Ferrari (local)

What follows the command is the user's request: something to note down about one of the family's companies, a card
to change, or a question about what the cards say. Do it with the **local** connector (`affari-ferrari-local`, added
to Claude Desktop on the developer's machine), never with the production one (`affari-ferrari`). If the local
connector isn't in this chat, or doesn't answer, tell the user in one line (it's set up in Claude Desktop's config,
and the app must be running on the developer's machine), and stop.

Everything else (how to read and write the cards, what to ask, how to answer) comes from the connector itself: follow
its instructions and what its tools say.
