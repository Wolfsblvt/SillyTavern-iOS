# Architecture

## Meaning

This describes the selected architectural boundary and proposed implementation seams for the companion; no runtime has yet been built. It records what must remain true, what can change after implementation evidence, and where ownership lies.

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

## Bridge boundary

Use existing ST extension APIs and actual source before adding thin, deliberately backward-compatible hooks. Source anchors (release branch, inspected during shaping):
- [ST extension context](https://github.com/SillyTavern/SillyTavern/blob/release/public/scripts/st-context.js) exposes chat/characters, selection, generate, save, event source, slash commands, macros and World Info.
- [Generation and rendering](https://github.com/SillyTavern/SillyTavern/blob/release/public/script.js) includes Generate(), messageFormatting(), stream events, message render events and persistence. The existing message formatter includes regex, formatting extension stages, Markdown, custom styles and sanitization.
- [Chat endpoints](https://github.com/SillyTavern/SillyTavern/blob/release/src/endpoints/chats.js) and [characters](https://github.com/SillyTavern/SillyTavern/blob/release/src/endpoints/characters.js) provide storage/list reads; the server's model generation endpoint is not a full conversation engine.

Bridge concrete commands and events that serve the first product: readiness/capabilities, list/select/open/new chat, history, send/stop/generate/continue/regenerate/swipe/edit/delete with native confirmations for destructive UI actions, draft state, selection and streaming/render events, runtime error, presentation mode, reconnect and resync. Keep one authoritative chat model in ST; native state is a projection for navigation and controls, not another writer. Prefer calling existing entry points with structured arguments and emitting typed snapshots/generation progress; where the ST entry point needs DOM state, adapt it narrowly without changing semantics. The stream token event may represent accumulated text, not an appendable delta; verify actual source semantics. Preserve stable conversation identity per instance; account for chat renames, groups, multiple conversations per character, and session loss. Reject stale events after switching sessions/chats. Avoid direct JSONL replacement or parallel native writes; existing server integrity checks are not a complete concurrency protocol. Document the actual residual desktop/mobile concurrent-write limitations.

Avoid a permanent server fork, cross-browser automation, repeated provider API implementation, or wholesale extraction/port of Generate/World Info/macros/STscript. A browser-side companion module injected by the app or installed as an extension can be evaluated; an upstream-supported bridge is preferred where a stable seam has earned its cost. Standard unmodified ST should remain a useful connection wherever compatible. Use the same WebKit page for full mode even if an app-side hook is temporarily unavailable.

## Trust and lifecycle

A connection targets a user-chosen hosted instance. Use the existing authentication session and preserve security checks (including CSRF). Support realistic HTTPS, authenticated/reverse-proxy connections, and supported LAN setups without normalizing disabled security, arbitrary certificate trust or remote exposure. Keep distinct instances/sessions separate; credentials in platform-protected storage when persisted, not in logs, exported settings or source. Restrict native bridge access to the selected trusted origin and expected main-frame context, with explicit method schemas, data-only payloads and navigation policy. A character, message, iframe, extension or arbitrary webpage is not authority for native filesystem, secrets, purchase, or other privileged actions. Preserve upstream sanitization and existing extension trust choices; no blanket claim that arbitrary user-supplied scripts are safe. Deliberately test bridge injection and malicious message content, accidental origin transition, and invalid input.

The OS can suspend or terminate WebKit. Save only useful native preferences/drafts as appropriate and rehydrate from the instance; recover the active chat and scroll position where possible. Do not retry sends blindly or claim a generated message saved until ST establishes it. Show meaningful reconnect/generation state, and distinguish foreground activity, interruption, persisted replies and background/push events. No dependence on an always-live hidden browser in the background.

## Notifications

The accepted feature is mobile-native notifications, independent of any eventual native implementation of a setting panel. Keep upstream changes small, backwards-compatible, and owned by the core repository. Define meaningful events first: reply/message committed when the app is not active, generation completion or failure where the actual backend/runtime can observe it, and opt-in event notifications that map to a real chat. Clarify whether the originating client is still executing and whether the result was actually persisted; an in-app notification or push does not keep browser-side generation alive. Remote notification of a generation surviving app suspension requires an actual owned generation lifecycle, not an APNs promise.

Apple [registration](https://developer.apple.com/documentation/usernotifications/registering-your-app-with-apns) and [APNs sender](https://developer.apple.com/documentation/usernotifications/sending-notification-requests-to-apns) require device tokens and an authorized provider. Do not ship a shared APNs signing key in the app, source, or user-hosted ST config. Evaluate a narrow official sender/relay that holds credentials for the official bundle ID, or a self-managed APNs provider for independently signed builds; settle trust, recurring cost, abuse prevention and privacy before activating live infrastructure. A notification payload should default to generic text plus a scoped opaque route reference, with optional previews only by explicit preference. User-hosted ST and the app remain the source of chat content; the relay does not receive messages or model credentials. Bind registration to the authenticated instance/user/device; handle token rotation, multiple devices, unregister/revoke, consent, foreground dedupe, invalid tokens, failed delivery, and safe deep-link resolution after reconnect. APNs delivery is best-effort, not a persistence or generation acknowledgment. No required relay for normal chat.

## Verification

Focused bridge tests for contracts, ordering, malformed input, lifecycle and generation correlation; integration with a real current ST instance and disposable synthetic cards/chats that exercise World Info, macros, STscript, regex/HTML, group conversation and an extension. Verify actual iPhone/iPad or simulator surfaces, then physical device where entitlement or lifecycle needs it. Compare native and full mode on the same runtime; test transcript scroll, streaming, large history, keyboard, accessibility and reconnection. Security-bearing bridge/notification work warrants an independent cold hostile review before public distribution. Actual proof of remote push requires a provisioned build, sender and device; mock success is not delivery.
