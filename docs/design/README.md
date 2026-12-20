# Design

## Meaning

This folder holds the accepted app design for SillyTavern for iOS: an interactive mockup of the whole app and the documents that explain it. Wolf ratified the rendered whole on 2026-12-17, after research in a real SillyTavern instance, two interview rounds, three explored conversation directions and one round of revisions. It is the baseline the native implementation starts from. The mockup and these documents carry the accepted experience. No app code exists yet, so nothing here describes a built product.

| Document | Owns |
| --- | --- |
| [DESIGN.md](../DESIGN.md) | The visual system: colours from the user's SillyTavern theme, type, shapes, depth, components |
| [Experience](experience.md) | Every screen, gesture and control, and the device layouts |
| [Implementation](implementation.md) | What is native and what is SillyTavern's page, which settings the design reads, and what the mockup could not prove |
| [mockup/](mockup/) | The ratified interactive reference |

The reasons behind the larger choices are in [Decisions](../DECISIONS.md), D06 onward.

## Open the mockup

The mockup is plain HTML and JavaScript modules and needs only Node.js:

```powershell
node docs/design/mockup/serve.mjs
```

Then open http://127.0.0.1:8130/. Pass another port as the first argument if 8130 is taken. Opening `index.html` directly from disk does not work, because browsers block ES modules on `file://`.

The bar above the device is a prototype control, not part of the design:
- **Device:** iPhone, Duo outer, Duo inner in both orientations, iPad, and iPad Split View.
- **Appearance and text size:** iOS appearance and text size.
- **Server, supporter and outer screen:** server state, supporter state, and what the Duo's outer screen shows. The open Duo stands beside its outer screen.
- **Jumps:** to every screen, plus scenarios such as the keyboard, notifications and failed generation.
- **SillyTavern settings:** SillyTavern theme (the themes SillyTavern ships with), avatar style and chat style.

The address keeps device, appearance, text size and theme. For example, `#device=phone&st=azure` opens iPhone with the Azure theme.

All characters, chats, art and server addresses in the mockup are synthetic and were made for it. The theme colours are taken from SillyTavern's bundled themes.

## How it was decided

1. **Research.** SillyTavern `release` 1.19.1 ([`82b64a4`](https://github.com/SillyTavern/SillyTavern/commit/82b64a45c34facbc98ff4b9f33c067d3ccab6a17)) ran in an isolated instance with synthetic characters and chats, and a local streaming model stand-in. It was viewed at phone, tablet and desktop sizes. The main findings that shaped the design:
   - There was no conversation header.
   - Recent Chats listed chat files instead of characters.
   - Everyday and expert actions were mixed together.
   - Rows of tiny icons sat on each message.
   - Quick Replies were a wrapping button wall.
   - Slash-command autocomplete covered the whole phone screen.
   - The rich message renderer worked well and was worth keeping.
2. **Interview.** Wolf answered two rounds. His words are recorded in the [design Work room](https://github.com/Wolfsblvt/emergency-meeting/issues/1193). He set the home model, reading-first text, first-class swipes without Regenerate or Continue, native Quick Replies, edge-back, the stage and the free/supporter boundary.
3. **Directions.** Three conversation directions were built: A (Page, reading first), B (Stage, presence first) and C (Thread, Discord-like). Wolf chose an **A-based mix**:
   - A as the base.
   - B's book split for the open Duo and as an optional always-on stage.
   - C's avatar-and-name headers only where the speaker changes in groups.
4. **Whole app and revision.** The full mockup was built on that base. Wolf then asked for two changes. Avatars follow SillyTavern's avatar shape instead of always being round. And the app should "look more like ST, than a generic SwiftUI app with no context". The result became the SillyTavern look, which he confirmed with "Yes, reads as ST".
5. **Ratification.** Wolf ratified the rendered whole on 2026-12-17 ("Ratify it").

## Changing the design

Implementation may refine values and details within this experience without another approval. A change to the experience itself is a design change. Examples: a different home model, moving swipes out of the bottom band, or dropping the SillyTavern look as the default. Show such a change to Wolf as a rendered alternative, and update the mockup and these documents together.
