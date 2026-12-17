# Decisions

## Meaning

Durable reasoned decisions from the founding co-design. Wolf's stated product direction is the authority for the selected experience; the technical and commercial translations here are Nyxara's initial proposals where not yet tested. No source implementation, license publication or store offer is implied.

## D01 — One existing frontend, not a second engine (2026-12-17)

**Selected:** The actual ST frontend lives in WebKit. SwiftUI owns useful native interaction and navigation. One retained runtime supplies the original full UI and the specialized companion mode.

**Why:** Generate(), World Info, macros, STscript, regex, tools, event hooks and extensions are core frontend behaviors, beyond the sparse backend APIs. A Swift port or wholesale backend extraction would duplicate logic and maintenance. Wolf explicitly cautioned against rebuilding and accepted the browser-runtime route. His maintainer role also makes deliberately stable upstream hooks realistic.

**Rejected:** API-only second implementation; headless remote browser as ordinary runtime; mandatory server plugin; web wrapper with no native daily experience. Reopen only if measured WebKit restrictions make the selected experience impossible, preserving the destination.

## D02 — Native shell, existing message renderer (2026-12-17)

**Selected first approach:** One embedded ST conversation surface inside a native chat screen. Keep the actual message renderer and DOM extensions; native composer/navigation/controls call existing behavior. Full mode reversibly restores the same page. This is a recommended implementation direction, not tested parity.

**Why:** ST's messageFormatting and render events support far more than Markdown. SwiftUI can stream plain text but does not natively render arbitrary ST HTML/CSS and web extension content. A webview per message would introduce layout/lifecycle overhead and fragment extension context. The early real test is a usable chat, rich renderer and mode switching against the same session.

## D03 — Free functionality with optional cosmetic support (2026-12-17)

**Owner direction:** “Default app, full SillyTavern functionality. Optional supporter tiers. Unlocking custom app icons, liquid glass (makes sense?) and custom different styles of the main app.” ST remains free and open source, with public buildable companion source once the baseline is ready.

**Recommendation:** Official App Store distribution is free with optional one-time StoreKit tiers; supporter extras may include authored alternative icons, extra curated appearance packs and commemorative treatments. The standard system-native appearance (including normal Liquid Glass on supported OS versions), regular themes/reading preferences, accessibility, all ST capabilities, server connections, updates, notifications, and full mode remain free. A specially designed glass-inspired cosmetic theme is fair as an extra, but don't paywall a system API or degrade the base experience. No feature limits or required subscription. Cosmetic source/assets should be public under appropriate licenses; custom independently signed builds remain freely buildable without a purchase or dependence on a private entitlement service. Official store entitlements are a supporter convenience/recognition mechanism, with restore and clear disclosure; do not make payment a license for the source.

**Open:** Amounts, tier names, tax/store terms, asset rights and proceeds destination (ST, companion, or both). Decide the contribution recipient transparently before actual offers. Apple's review and [IAP rules](https://developer.apple.com/app-store/review/guidelines/) apply; no approval guaranteed. AGPL-3.0 is a sensible same-upstream license candidate, but final license and integration boundary must be deliberately settled before public source release, not inferred merely from upstream's license.

## D04 — Notification capability without changing ST's product identity (2026-12-17)

Wolf explicitly selected native mobile notifications, including necessary core changes. Preserve client-side generation and backwards compatibility, with a bounded upstream contribution for actual notification registration/events as needed. APNs requires an authorized sender and valid app/device relationship; identify the sender/relay and it's privacy and operation costs before live use. No push key distribution or false background-generation claim. App-local foreground alerts alone do not satisfy the remote notification goal. Independent app builds and self-hosted ordinary use stay viable without a hosted relay.

## D05 — Publication at a meaningful baseline (2026-12-17)

The repository was created private by Wolf. Wolf authorized making it public once baseline and scaffolding are ready, with free builds. Current documentation-only source is not that baseline. Before the visibility change, exercise the free build path and inspect the exact candidate (including history/fixtures) for private data, credentials, license/asset/provenance and truthful readiness. Do not confuse visibility with signed build distribution, TestFlight, notarization or App Store approval. Upstream changes, public naming, store release and operation of paid infrastructure are distinct consequences.
