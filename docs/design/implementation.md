# Implementing the design

## Meaning

This is the handoff from the ratified design (2026-12-17) to native implementation. It states which part of each design element is drawn natively in SwiftUI and which comes from the retained SillyTavern page. It also lists the SillyTavern data the design depends on, and what the mockup could not prove. It applies the boundary in [Architecture](../ARCHITECTURE.md) and [D01–D02](../DECISIONS.md) and does not change it. It describes where the design meets the runtime, not a build plan. Implementation sequence and active Work live in the workplace. Field names below were read from SillyTavern `release` 1.19.1 ([`82b64a4`](https://github.com/SillyTavern/SillyTavern/commit/82b64a45c34facbc98ff4b9f33c067d3ccab6a17)); check them against the supported version before relying on them.

## Start from the mockup

Run the [mockup](README.md#open-the-mockup) and build against its experience: composition, hierarchy, interaction grammar and device layouts. Its DOM, CSS and synthetic data are a design artifact. Faithfulness means the same experience, not the same markup. When implementation evidence argues for a different experience, bring the rendered alternative back to Wolf instead of drifting from the reference.

## Native or web, per element

| Design element | Drawn by | Notes |
| --- | --- | --- |
| Tabs, Chats home, Library, profiles, Settings, sheets, menus | SwiftUI | Projections of server state. No second chat store. |
| Conversation header, stage, swipe bar, Quick Reply bar and tray, composer, key row, autocomplete | SwiftUI | These call existing SillyTavern behaviour through the bridge: send, stop, swipe, new swipe, Quick Reply execution, slash commands. |
| Transcript text and rich content | The retained SillyTavern page | Its own renderer keeps formatting, regex, HTML, extensions and sanitisation. The page's companion presentation applies the chat style and hides chrome the native shell replaces. |
| Message long-press menu | SwiftUI menu over the web transcript | Actions call SillyTavern's own message operations. |
| Full SillyTavern | The same retained page | Shown in original presentation. Same session, chat, draft and runtime. |

The theme reaches both sides at once. The web transcript already draws with the theme, because it is SillyTavern. The native shell reads the same values and draws its chrome with them, so the two halves cannot drift apart.

## What the design reads from SillyTavern

The appearance comes from the user's own SillyTavern settings. The page exposes them through `SillyTavern.getContext().powerUserSettings`. It also applies them as `--SmartTheme*` CSS variables on the document root.

| Design token or behaviour | SillyTavern setting |
| --- | --- |
| `st-body`, `st-em`, `st-underline`, `st-quote` | `main_text_color`, `italics_text_color`, `underline_text_color`, `quote_text_color` |
| `st-blur-tint`, `st-chat-tint` | `blur_tint_color`, `chat_tint_color` |
| `st-user-message`, `st-bot-message` | `user_mes_blur_tint_color`, `bot_mes_blur_tint_color` |
| `st-border`, `st-shadow`, shadow width, blur strength | `border_color`, `shadow_color`, `shadow_width`, `blur_strength` |
| Avatar shape | `avatar_style` (0 Circle, 1 Rectangle, 2 Square, 3 Rounded) |
| Chat style | `chat_display` (0 Flat, 1 Bubbles, 2 Document) |
| Message details | `timestamps_enabled`, `mesIDDisplay_enabled`, `timer_enabled` |
| Chat background | The active SillyTavern background |
| Favourites strip | Character favourites (`fav`) |
| Pinned Quick Replies | **No SillyTavern home yet.** Wolf decided they are stored in SillyTavern per user account. This needs a storage location, either an existing extension setting or a small, backwards-compatible addition. |

Follow theme changes live: when the user switches theme in full SillyTavern, the native chrome updates without a restart. `font_scale` and `chat_width` are SillyTavern's desktop sizing. The app follows Dynamic Type and its own measure instead.

`custom_css` is applied by the page and therefore reaches the web transcript and full SillyTavern. It does not reach native chrome, and the design does not try to translate it.

## Rebuilt rather than reused

- **Slash-command and macro autocomplete** is rebuilt as a compact native list. SillyTavern's popup fills the phone screen. Data comes from the page's command and macro registries, never from a second parser.
- **The Quick Reply bar** is rebuilt natively from `quickReplyApi`, including nested sets, instead of showing SillyTavern's wrapping button wall.
- **The phone layout of the transcript.** The page's companion presentation must hide SillyTavern's own top bar, drawers, send form and Quick Reply bar, because native controls replace them. Runtime-required DOM must stay intact.

## Not in SillyTavern's model

- **No Regenerate and no Continue** in the app's UI. They stay available in full SillyTavern, and SillyTavern itself is unchanged.
- **A new swipe** uses SillyTavern's own swipe generation. **Pull past the last swipe** is the same action.
- **Undo after delete** must not delay or fake the delete. Either restore through SillyTavern or hold the deletion until undo expires, and decide which with real persistence behaviour in hand.

## Assets and rights

- **Noto Sans** is SIL Open Font License and is bundled with the app.
- **Icons** in the mockup are hand-drawn stand-ins. The app uses SF Symbols where a symbol exists. SillyTavern-specific marks (≡ menu, paper plane, square checkbox) need a native equivalent that keeps their look.
- **Character art, sprites and chats** are always the user's own, from their server. The mockup's art and text are synthetic and must not ship as content.

## What the mockup could not prove

- It ran in Chromium on Windows, not iOS WebKit or a device. Real touch, long-press, the keyboard, safe areas, the Duo fold and gesture conflicts are unobserved.
- Text rendered in Segoe UI, because Noto Sans was not installed.
- The full SillyTavern view was a stand-in, not the live page, and no bridge or integration exists.
- Reduced motion and keyboard-only use were not exercised.
- The Impeccable detector did not run (its engine was not installed), so there is no detector result.

Each item becomes a real check once the app runs against a test instance.
