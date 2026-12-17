# Architecture

## Meaning

This describes the companion's architectural boundary and how the first tranche implements it: one retained SillyTavern page per server, the app-injected adapter and its bridge, presentation modes, trust and lifecycle. It records what must remain true, what can change after implementation evidence, and where ownership lies. Notifications remain design only.

## One SillyTavern runtime

```mermaid
flowchart TD
    A["Native SwiftUI: chats, characters, composer, controls"]
    B["Narrow typed native / JavaScript bridge"]
    C["Retained SillyTavern WebKit page"]
    D["Existing ST generation, formatting, world info, macros, scripts and extensions"]
    E["Existing hosted ST server and user data"]
    F["Configured inference providers"]
    A <--> B
    B <--> C
    C --> D
    D <--> E
    E <--> F
```

The embedded page is a live application runtime, not a hidden second client beside a Swift reimplementation. Keep its actual DOM and event lifecycle. The companion renders native shell/navigation, character and history views, app settings, message composer and selected native actions. Prefer a single WebKit transcript drawing with the original sanitized HTML, CSS and extension behavior; avoid spawning a web view per message or serializing untrusted HTML into arbitrary native commands. In companion mode, restyle/arrange the visible conversation region while leaving runtime-required DOM intact. Full mode restores ST presentation; the same session, selection, draft and runtime survive the transition. A distinct simpler native rendering mode may be considered later, not at the cost of the default compatibility. The ratified design's split between native and page-drawn elements, and the SillyTavern settings its look reads, are in [Implementing the design](design/implementation.md).

Apple's [WebKit for SwiftUI](https://developer.apple.com/documentation/webkit/webkit-for-swiftui) exposes WebPage separately from WebView on newer platforms; choose it or WKWebView based on actual lifecycle and bridge support. Qualify page retention and visibility, not just API names. No detached view assumption should become a guarantee of background execution.

## As built

The first tranche implements this boundary as follows.

- **One page per server.** `STRuntime` owns one `WKWebView` for the active server. Its `WKWebsiteDataStore` is keyed by the saved server's identifier, so each server keeps its own cookies and session. The view is reparented between containers, never recreated. `WebViewPlacement` gives it to the most recent visible claimant: the conversation, full SillyTavern, or a sign-in step. With no visible claimant it rests in an off-screen parking container inside the window, so the page keeps running while the user browses native screens. WKWebView was chosen over WebKit for SwiftUI's `WebPage`, which needs iOS 26 and offers no reparenting of one live page across containers ([D18](DECISIONS.md)).
- **The adapter.** The app injects `companion.css` at document start and `companion.js` at document end, into the main frame only. The adapter runs in the page's own JavaScript world because it calls `SillyTavern.getContext()`. It exposes `window.STCompanion.call(method, args)` for the app and posts typed events (`ready`, `chat`, `theme`, `background`, `messageMenu`, and others) to the `stCompanion` message handler. Every app action goes through SillyTavern's own functions and slash commands: sending, swipes, edits, deletes, branches, checkpoints, chat and persona switching, the connection profile and the preset. The adapter neither reimplements nor writes chat files.
- **Presentation.** Companion mode adds classes to `body`. The CSS then hides SillyTavern's top bar, panels and input form, pads `#chat` by the native header and dock heights the app reports, and optionally applies the iOS look. Full mode removes the classes and opens the requested panel. Both modes are the same live page, so a switch never reloads.
- **Look.** The adapter reports SillyTavern's theme (`power_user` colours, shadow, blur, chat display, avatar style) and the current background. The native palette draws from it, and it updates on SillyTavern's `THEME_UPDATED` and `BACKGROUND_CHANGED` events.
- **Core changes.** What SillyTavern lacked went into core as small upstream pull requests rather than adapter workarounds ([D16](DECISIONS.md)): `sendChatInput` and `isGenerating` on the context, and the two events. The adapter checks for them and reports a too-old server by name. [Development](DEVELOPMENT.md#minimum-sillytavern) lists them.

## Bridge boundary

Use existing ST extension APIs and actual source before adding thin, deliberately backward-compatible hooks. Source anchors (release branch, inspected during shaping):
- [ST extension context](https://github.com/SillyTavern/SillyTavern/blob/release/public/scripts/st-context.js) exposes chat/characters, selection, generate, save, event source, slash commands, macros and World Info.
- [Generation and rendering](https://github.com/SillyTavern/SillyTavern/blob/release/public/script.js) includes Generate(), messageFormatting(), stream events, message render events and persistence. The existing message formatter includes regex, formatting extension stages, Markdown, custom styles and sanitization.
- [Chat endpoints](https://github.com/SillyTavern/SillyTavern/blob/release/src/endpoints/chats.js) and [characters](https://github.com/SillyTavern/SillyTavern/blob/release/src/endpoints/characters.js) provide storage/list reads; the server's model generation endpoint is not a full conversation engine.

Bridge concrete commands and events that serve the first product: readiness/capabilities, list/select/open/new chat, history, send/stop/generate/continue/regenerate/swipe/edit/delete with native confirmations for destructive UI actions, draft state, selection and streaming/render events, runtime error, presentation mode, reconnect and resync. Keep one authoritative chat model in ST; native state is a projection for navigation and controls, not another writer. Prefer calling existing entry points with structured arguments and emitting typed snapshots/generation progress; where the ST entry point needs DOM state, adapt it narrowly without changing semantics. The stream token event may represent accumulated text, not an appendable delta; verify actual source semantics. Preserve stable conversation identity per instance; account for chat renames, groups, multiple conversations per character, and session loss. Reject stale events after switching sessions/chats. Avoid direct JSONL replacement or parallel native writes; existing server integrity checks are not a complete concurrency protocol. Document the actual residual desktop/mobile concurrent-write limitations.

Avoid a permanent server fork, cross-browser automation, repeated provider API implementation, or wholesale extraction/port of Generate/World Info/macros/STscript. A browser-side companion module injected by the app or installed as an extension can be evaluated; an upstream-supported bridge is preferred where a stable seam has earned its cost. Standard unmodified ST should remain a useful connection wherever compatible. Use the same WebKit page for full mode even if an app-side hook is temporarily unavailable.

## Trust and lifecycle

A connection targets a user-chosen hosted instance. Use the existing authentication session and preserve security checks (including CSRF). Support realistic HTTPS, authenticated/reverse-proxy connections, and supported LAN setups without normalizing disabled security, arbitrary certificate trust or remote exposure. Keep distinct instances/sessions separate; credentials in platform-protected storage when persisted, not in logs, exported settings or source. Restrict native bridge access to the selected trusted origin and expected main-frame context, with explicit method schemas, data-only payloads and navigation policy. A character, message, iframe, extension or arbitrary webpage is not authority for native filesystem, secrets, purchase, or other privileged actions. Preserve upstream sanitization and existing extension trust choices; no blanket claim that arbitrary user-supplied scripts are safe. Deliberately test bridge injection and malicious message content, accidental origin transition, and invalid input.

As built, the app accepts events only from the main frame of the server's own origin: scheme, host and effective port. It decodes them into typed models and treats them as untrusted data. Because the adapter lives in the page's JavaScript world, any script running there could call or imitate it, including SillyTavern extensions. The bridge therefore offers no capability beyond what that page could already do by itself. It reads display state, and it triggers SillyTavern actions the page can trigger anyway. It exposes no files, Keychain, purchases or other native privileges. Off-server links open in Safari only after a tap. Redirects through a sign-in proxy still load. Other URL schemes stay closed except `mailto`. Basic-auth answers go only to the server's host and are kept in the Keychain. A cold hostile review of this boundary is owed before public distribution.

The OS can suspend or terminate WebKit. Save only useful native preferences/drafts as appropriate and rehydrate from the instance; recover the active chat and scroll position where possible. Do not retry sends blindly or claim a generated message saved until ST establishes it. Show meaningful reconnect/generation state, and distinguish foreground activity, interruption, persisted replies and background/push events. No dependence on an always-live hidden browser in the background.

As built, a server that goes away does not end the session. Once SillyTavern has been ready, the app holds what is on screen in an offline state with a Retry, and the composer waits. It asks the server through the page whether it answers when the network changes, when the app returns to the foreground, and every 15 seconds while offline. A page that is still alive carries on when the server answers again, without a reload. A page that is gone, because its process ended or a reload failed, is loaded again, and the chat that was open opens again; the scroll position is not restored. A 5xx or a page that never gets ready while reloading also counts as offline. Before the first ready, the same failures show the connection error instead. Nothing is resent: a send that fails while offline stays SillyTavern's own failure. Long histories load the way SillyTavern loads them, with its Show more messages.

## Notifications

The accepted feature is mobile-native notifications, independent of any eventual native implementation of a setting panel. Keep upstream changes small, backwards-compatible, and owned by the core repository. Define meaningful events first: reply/message committed when the app is not active, generation completion or failure where the actual backend/runtime can observe it, and opt-in event notifications that map to a real chat. Clarify whether the originating client is still executing and whether the result was actually persisted; an in-app notification or push does not keep browser-side generation alive. Remote notification of a generation surviving app suspension requires an actual owned generation lifecycle, not an APNs promise.

Apple [registration](https://developer.apple.com/documentation/usernotifications/registering-your-app-with-apns) and [APNs sender](https://developer.apple.com/documentation/usernotifications/sending-notification-requests-to-apns) require device tokens and an authorized provider. Do not ship a shared APNs signing key in the app, source, or user-hosted ST config. Evaluate a narrow official sender/relay that holds credentials for the official bundle ID, or a self-managed APNs provider for independently signed builds; settle trust, recurring cost, abuse prevention and privacy before activating live infrastructure. A notification payload should default to generic text plus a scoped opaque route reference, with optional previews only by explicit preference. User-hosted ST and the app remain the source of chat content; the relay does not receive messages or model credentials. Bind registration to the authenticated instance/user/device; handle token rotation, multiple devices, unregister/revoke, consent, foreground dedupe, invalid tokens, failed delivery, and safe deep-link resolution after reconnect. APNs delivery is best-effort, not a persistence or generation acknowledgment. No required relay for normal chat.

## Verification

Focused bridge tests for contracts, ordering, malformed input, lifecycle and generation correlation; integration with a real current ST instance and disposable synthetic cards/chats that exercise World Info, macros, STscript, regex/HTML, group conversation and an extension. Verify actual iPhone/iPad or simulator surfaces, then physical device where entitlement or lifecycle needs it. Compare native and full mode on the same runtime; test transcript scroll, streaming, large history, keyboard, accessibility and reconnection. Security-bearing bridge/notification work warrants an independent cold hostile review before public distribution. Actual proof of remote push requires a provisioned build, sender and device; mock success is not delivery.
