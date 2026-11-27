# Ideas

Things the user liked and wants to come back to later, but not now. Nothing here is built into the app or decided.
When one is picked up, it goes through the usual options round and ends up in `docs/DECISIONS.md`; then mark it done
here.

Each idea has its options page (if there is one) in `~/Projects/personal/orgnotes-data/ideas/<name>/`, with the files
it was built from in `source/` (`options.json`, `options.css`, `stub.js`, for the `html-alternatives` skill's
`inject.py`). Like `orgnotes-data/explorations/`, the pages are a copy of the prototype at the time and aren't kept in
sync with it.

## 1. Frosted glass

*Saved 2026-11-26. Not started.*

> "I love the transparency, the blur of it, the main card background color and opacity"
> "I really like those alternatives. Save them somewhere."

It started from option 4, "Frosted glass", of a desktop widget made in another project
(`~/general/bfcm-widget-alternatives/index.html?o=4`). The glass recipe:

```css
background: rgba(32,28,24,.42);                 /* warm dark tint at 42% */
backdrop-filter: blur(22px) saturate(1.5);
border: 1px solid rgba(255,255,255,.1);
box-shadow: 0 8px 30px rgba(0,0,0,.25);
color: #f6f1ea;                                   /* muted text: rgba(255,255,255,.6–.7) */
```

Glass needs a picture behind it, so the page gets a wallpaper: the company's cover image when it has one (only
Northwind today), else a soft mesh of its own colours, deepened with its `--h-fg` so the dark glass doesn't look
muddy. The list page gets a mesh of several companies' colours.

**Options page:** `~/Projects/personal/orgnotes-data/ideas/glass/index.html` (open it with
`?o=1#/company/northwind-labs`; also in `~/general/glass-alternatives/`). 10 options plus "Now", across every page of
the app:

1. **Frosted glass**: the widget's look as is; the picture fills the window, every card is the dark glass.
2. **Tiles**: each entry its own glass tile, three across (dragging works in both directions).
3. **One sheet**: the company and its entries on a single pane of glass, split by a hairline.
4. **On the wallpaper**: name and details right on the picture; only the entries are glass.
5. **Floating rows**: no panel; every entry its own glass row, floating with a small gap.
6. **Colours behind**: always the company's colours behind the glass, picture or not.
7. **Soft wallpaper**: the picture blurred and dimmed, the glass a bit clearer.
8. **Side by side**: the company a sticky glass column on the left, the entries on the right.
9. **Company tint**: the glass in the company's colour instead of warm grey (barely differs on Northwind).
10. **Light glass**: the same blur, but white glass with dark text, which keeps the app light.

**Open when it's picked up:**

- It breaks the "light only" rule (all but option 10). That rule would need to change.
- The cover band is gone in every option (the wallpaper replaces it), so changing the cover has no place to click.
- Only Northwind has a picture; the others rely on the colour mesh.
- The options page was built on the app as of decision 10 (entries as rows). Rebuild it from `source/` if the app
  has moved on.
