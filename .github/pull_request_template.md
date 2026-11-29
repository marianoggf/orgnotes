## Issue

<!-- Link the Linear issue when there is one, then say what the change comes from. -->

> [!NOTE]
> **The one thing a reviewer must not miss**, such as what stays as it is or what ships first. Delete this note when there is none.

## Stakes Level

- [ ] High — affects core flows, billing, or wide blast radius
- [ ] Medium — affects a feature but limited in scope
- [ ] Low — cosmetic, copy, or low-traffic area

One line on what the change can reach.

## Confidence Level

- [ ] High — well-understood area, good test coverage
- [ ] Medium — some unknowns but reasonable confidence / test coverage
- [ ] Low — unfamiliar territory, limited testing, or complex interactions

## Description

- **Each change, led in bold**, then the reason or the detail a reviewer couldn't infer from the diff.

## Screenshots

| Before | After |
| --- | --- |
| ![What the screen showed before](…) | ![What it shows now](…) |

Delete this section when nothing visible changed.

## How has this been tested?

### Automated tests

- `bin/ci`: the runs, assertions and failures line. New: what the new tests check.

### Manual tests

- What was opened in the app, and where, and which checklist in `docs/qa/` was run. Not run: what still wasn't checked.

## Dependencies

None.
