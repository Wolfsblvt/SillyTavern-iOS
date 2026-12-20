# Decisions

## Meaning

Durable reasoned decisions from the founding co-design. Wolf's stated product direction is the authority for the selected experience; the technical and commercial translations here are Nyxara's initial proposals where not yet tested. No source implementation, license publication or store offer is implied. D06 to D14 record the app design Wolf ratified on 2026-12-17. Their owner direction is quoted; the surrounding wording is Tala's account of the design co-design.

## D01 — One existing frontend, not a second engine (2026-12-17)

**Selected:** The actual ST frontend lives in WebKit. SwiftUI owns useful native interaction and navigation. One retained runtime supplies the original full UI and the specialized companion mode.

**Why:** Generate(), World Info, macros, STscript, regex, tools, event hooks and extensions are core frontend behaviors, beyond the sparse backend APIs. A Swift port or wholesale backend extraction would duplicate logic and maintenance. Wolf explicitly cautioned against rebuilding and accepted the browser-runtime route. His maintainer role also makes deliberately stable upstream hooks realistic.

**Rejected:** API-only second implementation; headless remote browser as ordinary runtime; mandatory server plugin; web wrapper with no native daily experience. Reopen only if measured WebKit restrictions make the selected experience impossible, preserving the destination.

## D02 — Native shell, existing message renderer (2026-12-17)

**Selected first approach:** One embedded ST conversation surface inside a native chat screen. Keep the actual message renderer and DOM extensions; native composer/navigation/controls call existing behavior. Full mode reversibly restores the same page. This is a recommended implementation direction, not tested parity.

**Why:** ST's messageFormatting and render events support far more than Markdown. SwiftUI can stream plain text but does not natively render arbitrary ST HTML/CSS and web extension content. A webview per message would introduce layout/lifecycle overhead and fragment extension context. The early real test is a usable chat, rich renderer and mode switching against the same session.

## D03 — Free functionality with optional cosmetic support (2026-12-17)

**Standing:** The free app and cosmetic-only support still apply. [D22](#d22--one-permanent-supporter-purchase-2026-12-20) replaced the tiers recommended below with a single purchase on 2026-12-20, and named the recipient.

**Owner direction:** “Default app, full SillyTavern functionality. Optional supporter tiers. Unlocking custom app icons, liquid glass (makes sense?) and custom different styles of the main app.” ST remains free and open source, with public buildable companion source once the baseline is ready.

**Recommendation:** Official App Store distribution is free with optional one-time StoreKit tiers; supporter extras may include authored alternative icons, extra curated appearance packs and commemorative treatments. The standard system-native appearance (including normal Liquid Glass on supported OS versions), regular themes/reading preferences, accessibility, all ST capabilities, server connections, updates, notifications, and full mode remain free. A specially designed glass-inspired cosmetic theme is fair as an extra, but don't paywall a system API or degrade the base experience. No feature limits or required subscription. Cosmetic source/assets should be public under appropriate licenses; custom independently signed builds remain freely buildable without a purchase or dependence on a private entitlement service. Official store entitlements are a supporter convenience/recognition mechanism, with restore and clear disclosure; do not make payment a license for the source.

**Open:** Amounts, tier names, tax/store terms, asset rights and proceeds destination (ST, companion, or both). Decide the contribution recipient transparently before actual offers. Apple's review and [IAP rules](https://developer.apple.com/app-store/review/guidelines/) apply; no approval guaranteed. AGPL-3.0 is a sensible same-upstream license candidate, but final license and integration boundary must be deliberately settled before public source release, not inferred merely from upstream's license.

## D04 — Notification capability without changing ST's product identity (2026-12-17)

Wolf explicitly selected native mobile notifications, including necessary core changes. Preserve client-side generation and backwards compatibility, with a bounded upstream contribution for actual notification registration/events as needed. APNs requires an authorized sender and valid app/device relationship; identify the sender/relay and it's privacy and operation costs before live use. No push key distribution or false background-generation claim. App-local foreground alerts alone do not satisfy the remote notification goal. Independent app builds and self-hosted ordinary use stay viable without a hosted relay.

## D05 — Publication at a meaningful baseline (2026-12-17)

The repository was created private by Wolf. Wolf authorized making it public once baseline and scaffolding are ready, with free builds. Current documentation-only source is not that baseline. Before the visibility change, exercise the free build path and inspect the exact candidate (including history/fixtures) for private data, credentials, license/asset/provenance and truthful readiness. Do not confuse visibility with signed build distribution, TestFlight, notarization or App Store approval. Upstream changes, public naming, store release and operation of paid infrastructure are distinct consequences.

**Standing:** public since 2026-12-17, once the first tranche compiled and passed its unit tests on the macOS runner. Before the change the whole history, branches, pull-request text and commit messages were checked for private hosts, credentials and personal data (none; the only addresses are invented examples), and the bundled fonts carry their OFL text. No signed build is distributed publicly; Wolf's own devices get theirs through the Wolf Ops signing lane.

## D06 — The ratified app design is the implementation baseline (2026-12-17)

**Decision:** The interactive [design mockup](design/mockup/) and its documents ([DESIGN.md](DESIGN.md), [Experience](design/experience.md), [Implementation](design/implementation.md)) are the accepted experience the native app is built from. Wolf ratified the rendered whole: "Ratify it."

**Why:** Wolf wanted the UI, UX, look and feel designed "first, before building the app", from a mockup of "all the important parts", after real research and an interview. A ratified executable reference keeps scaffolding from hardening a design nobody chose.

**Current consequence:** Implementation follows the mockup's experience, not its markup. A change to the experience goes back to Wolf as a rendered alternative (see [Design](design/README.md#changing-the-design)).

**Sources:** [design Work room](https://github.com/Wolfsblvt/emergency-meeting/issues/1193); ratification in Wolf's Claude Code session with Tala, 2026-12-17.

## D07 — Home lists characters and groups, not chat files (2026-12-17)

**Decision:** The home screen has one row per character or group, showing its latest conversation, under a strip of favourite avatars. A separate Library holds everyone else. A character's other chats open from the conversation header and the profile.

**Why:** Wolf: "I feel like we should have one row per character/group, yes. Treat those as 'chats conversations'." In research, SillyTavern's Recent Chats listed one row per chat file, so one character with three histories appeared three times.

**Rejected:** A list of chat files, as SillyTavern shows it. Parallel histories as a first-class view ("not worth considering now").

## D08 — Reading-first conversation: the A-based mix (2026-12-17)

**Decision:** Text uses the full width with no avatars beside 1:1 messages. The character lives in the header and on an optional stage. Swipes, pinned Quick Replies and the composer sit together at the bottom. The open Duo uses a book split with the stage beside the chat. Groups show avatar and name only where the speaker changes. Wolf chose this "A-based mix" from three built directions.

**Why:** Wolf wanted text in focus, with the character's avatar or sprite present, and suggested that in 1:1 "an avatar being in the header instead of next to the messages" is more reasonable. Direction A gave the text the whole width and kept the main controls under the thumb.

**Rejected:** B, Stage, as the base: art always on screen, folding away while reading. Its book split survives for the open Duo, and it remains an optional always-on stage. C, Thread, Discord-like, with avatar, name and time on every turn: it spends width and attention on 1:1 chats. Its speaker headers survive for groups. Telegram-style bubbles as the default: Wolf: "You are very much right about the 'like Telegram'. I am wrong about that." Bubbles remain a chat style.

## D09 — Swipes replace Regenerate and Continue (2026-12-17)

**Decision:** Swipes are first-class: a docked swipe bar with previous, counter, next and New, plus dragging the last reply. Pulling past the last swipe makes a new one. The app has no Regenerate and no Continue action.

**Why:** Wolf: "A new swipe is superior to a regenerate in 100% of all cases." And: "Continue doesn't work on Chat Completion APIs really, which is now likely >90% of all ST users." Flows like his own "continue from here" run as Quick Replies.

**Current consequence:** Regenerate and Continue stay available in full SillyTavern, and SillyTavern itself is unchanged.

## D10 — Left edge goes back; swipes take the drag on the reply (2026-12-17)

**Decision:** The left screen edge always navigates back, can be turned off in Settings, and is backed by a permanent back button. Changing swipe uses a horizontal drag on the last reply.

**Superseded:** Wolf's first-round idea of trading the system back-swipe for message swipes: "we can trade the normal 'swipe to move back' gesture for swiping through messages by default." In round two he settled it: "Outmost edge should be navigate back, always. Toggleable in settings though."

## D11 — Quick Replies and autocomplete are native; pins live in SillyTavern (2026-12-17)

**Decision:**
- The existing Quick Reply sets render as native controls, including nested sets in a tray.
- One or two pinned replies sit on the swipe bar.
- The pinned choice is stored in SillyTavern for the user's account.
- Slash-command and macro autocomplete are rebuilt as a compact native list, with a key row for `*…*`, `"…"`, `/` and `{{ }}`.

**Why:** Wolf: Quick Replies "should use the existing quick reply bar functionality, but render them much better and utilize them as a native iOS app would." And: "Pinned buttons should live in ST. Configured for your account/user." And: "STscript autocomplete is bad on mobile. We should likely rebuild that. Same for Macro autocomplete." Research showed eight Quick Replies took three rows at phone width, and autocomplete covered the whole screen.

**Open:** Where SillyTavern stores the pins. See [Implementation](design/implementation.md).

## D12 — The app looks like the user's SillyTavern (2026-12-17)

**Decision:** The default look is drawn from the user's active SillyTavern theme:
- its colours, blur tint, border, text shadow, chat background, chat style and message details
- Noto Sans
- SillyTavern's own marks: square checkboxes, ≡ menu, paper plane, gold favourites

Avatars follow SillyTavern's avatar style: Circle by default, or Square, Rounded or Rectangle. A plain iOS look stays available in Settings.

**Why:** On the first whole mockup, Wolf said: "*Try* to make the app look more like ST, than a generic SwiftUI app with no context." And on avatars: "Round is nice. As a default. But it should follow the ST setting of square or rectangle etc." He confirmed the result: "Yes, reads as ST".

**Superseded:** The round-two direction of a "calm, system-native shell with color for SillyTavern itself" as the default. It survives as the optional iOS look.

## D13 — Supporter extras are character colours, icons and per-character style (2026-12-17)

**Decision:** The paid supporter extras are:
- the app's colour following the character, picked from their avatar, with the standard colour as fallback
- extra app icons
- per-character style overrides

The SillyTavern look, the iOS look, all themes, text sizes and every function stay free. This applies D03 to the ratified design.

**Why:** Wolf: "Using dynamic colors from the character and its avatar should be a paid feature." And: "Supporters receive more app icons, dynamic options for the auto apply or overrides on the character styling."

**Open:** Extracting colour with Apple Intelligence on supporting devices is Wolf's idea to explore. It and its use for expression sprites need their own decision before design treats them as real.

## D14 — Mid-chat controls are the AI configuration; World Info gets its own planning (2026-12-17)

**Decision:** The conversation's quick-access sheet holds the connection profile, sampler preset, reasoning effort and temperature. Persona is switched in Settings, not mid-chat. ([D19](#d19--persona-connections-are-part-of-the-first-app-2026-12-18) adds the chat's title sheet as a second way in.) World Info opens in full SillyTavern until it has its own mobile design.

**Why:** Wolf: "Connection profile and AI sampler settings is the most obvious one. People regularly tune those." And: "Persona, I don't think get switched that often in a chat tbh." He also said World Info "is basically the heart of ST" and "we likely have to do this in a separate big planning session."

## D15 — Licensed under AGPL-3.0, like SillyTavern (2026-12-17)

**Decision:** The app's source is licensed under the GNU Affero General Public License v3.0, the same licence as SillyTavern.

**Why:** Wolf: "Use the same license as ST."

**Current consequence:** The repository carries `LICENSE`. Publication still waits for the first buildable baseline and its public-readiness check.

## D16 — Change SillyTavern core instead of working around it (2026-12-17)

**Decision:** When the app needs something SillyTavern lacks, such as an event, an API or a presentation mode, the change goes into SillyTavern core. It goes upstream as small, separately reviewable pull requests against `staging`, following SillyTavern's own principles. The app does not add workarounds for missing core behaviour.

**Why:** Wolf is a SillyTavern maintainer: "do not hesitate to extend, add or update functionality in core SillyTavern. We can do that. Especially if it improves ST as a whole, but also if it makes our live easier for the app." And: "Do make this easy, not work on workarounds, missing events, etc. We can add stuff to core, following SillyTavern's principles. Ideally, you'd batch changes into separate PRs though, not one huge PR. To be testable and reviewable."

**Superseded:** The bootstrap rule that core changes needed their own separately authorized contribution, and the Plan's preference for existing APIs over core additions.

**Current consequence:** The app's minimum supported SillyTavern version is the first release that contains the core changes it relies on. Existing SillyTavern users keep backwards-compatible behaviour.

## D17 — Build on GitHub-hosted macOS runners (2026-12-17)

**Decision:** The app is built and tested on GitHub-hosted macOS runners through a manually dispatched workflow, following the Wolf Ops iOS build route. Signing and device or TestFlight delivery go through the Wolf Ops signing lane.

**Why:** Wolf: "Use Mac builds with the Mac action runner as Ops documents for the builds. I do not own a Mac, and won't plan to anytime soon. This is the only way."

**Current consequence:** No local build exists on Windows. While the repository was private every run used billed minutes and was dispatched by hand. Since it became public on 2026-12-17, runs are free and the workflow runs on every pull request and push to `main`. It builds with Xcode 27, because the iPhone Duo gives its inner display only to apps built with the iOS 27.1 SDK or later. It also builds the unsigned device app that the Wolf Ops first-party lane fetches, signs and publishes, as it does for Foldfinch; this repository holds nothing signing-related.

## D18 — One retained WKWebView with an injected adapter, on iOS 18 and later (2026-12-17)

**Decision:** The app hosts SillyTavern in one `WKWebView` per server and reparents that view between the conversation, full SillyTavern and sign-in. The app injects its own page adapter (`companion.js`, `companion.css`) as user scripts. It is not a SillyTavern extension the user installs. The app targets iOS and iPadOS 18 and later.

**Why:** Tala's implementation judgment as A's Work Lead. WebKit for SwiftUI's `WebPage` needs iOS 26 and offers no way to move one live page between containers, and the product depends on the page never reloading when the presentation changes. An injected adapter works on any SillyTavern that has the needed core APIs, with nothing for the user to install. It also versions with the app that relies on it. iOS 18 is the lowest release with the SwiftUI APIs the ratified design uses directly, such as `Tab`, `TextSelection` and `Group(subviews:)`. It runs on iPhones back to the XS.

**Rejected:** `WebPage` (iOS 26 only, no reparenting). A SillyTavern extension as the adapter: a per-server install step, and a version skew between app and extension. An iOS 17 floor: it would need fallbacks for the design's tab, text-selection and container APIs for a shrinking set of devices.

**Current consequence:** The bundle identifier is `com.wolfsblvt.sillytavern`, provisional until the Wolf Ops signing lane confirms it. The adapter's needed core APIs set the minimum SillyTavern version ([D16](#d16--change-sillytavern-core-instead-of-working-around-it-2026-12-17)).

## D19 — Persona connections are part of the first app (2026-12-18)

**Decision:** The app shows and changes SillyTavern's persona locks natively: for the chat, for the character or group, and the default. It also puts SillyTavern's question when several personas are connected. The way in is the chat's title sheet and Settings, not the quick-access sheet.

**Why:** Wolf asked whether the app uses "the sophisticated ST system that I have built to connect Persona to characters", and then: "Yeah, those connections should be in the first prototype, that makes sense." Persona switching stays out of the quick-access sheet because he had said it doesn't happen often in a chat. The title sheet already answers which chat this is, so who the user is in it belongs there.

**Standing:** Wolf settled that the connections belong in the first app. The form of the page and the question is Tala's design. Wolf was shown it on 2026-12-18, and it remains open to his changes.

**Current consequence:** The app needs the persona events and state from [SillyTavern#6430](https://github.com/SillyTavern/SillyTavern/pull/6430). With an older SillyTavern it only switches personas.

## D20 — Reply notifications without a push service (2026-12-18)

**Decision:** "The reply is ready" comes from the app itself. iOS holds a background download open against the user's own server until the reply ends, then wakes the app, which posts a local notification. No Apple push, no sender and no relay take part.

**Why:** [D04](#d04--notification-capability-without-changing-sts-product-identity-2026-12-17) expected an authorized Apple push sender. That would be a service somebody has to run and pay for, that learns when people chat, and that independently built apps couldn't use. For replies the app itself requested, the server already keeps the answer, so waiting for it needs nothing new between the user and their server.

**Alternatives:** A push relay stays the way for notifications that start elsewhere, such as a message written from another device. Keeping the app awake with silent audio or location would misuse those permissions.

**Standing:** Tala's choice of route within D04, on 2026-12-18. Wolf had asked for a focus on generation while the app is minimized. D04's push sender remains open and unbuilt.

**Current consequence:** Nothing arrives after the user swipes the app away, or while the phone can't reach the server. The notification never shows the reply's text. The design's third switch, "only when I've left the chat", has no case yet: SillyTavern doesn't change chats while it writes, so the two switches say "when you've left the app".

## D21 — Status lines sit below the header (2026-12-19)

**Decision:** A short text an extension keeps in view shows on one line below the chat's header. Several fold into that line and unfold on a tap.

**Why:** Such a text is there to be seen while reading, and the bottom already has the swipe bar, Quick Replies and the composer.

**Alternatives:** A line above the composer is closer to the thumb, but adds a third row there and goes away while typing. A sign in the header takes no room, but shows its text only after a tap.

**Standing:** Wolf chose it on 2026-12-19 from rendered alternatives of all three: "Below the header". It adds to the design he ratified on 2026-12-17.

**Current consequence:** The lines come from SillyTavern's own list ([SillyTavern#6456](https://github.com/SillyTavern/SillyTavern/pull/6456)), so the web interface shows them too. Without it the app has none.

## D22 — One permanent supporter purchase (2026-12-20)

**Decision:** The App Store build offers one optional, permanent purchase. It unlocks the looks from [D13](#d13--supporter-extras-are-character-colours-icons-and-per-character-style-2026-12-17): extra app icons, character colours and per-character style. Everything else is free, without ads, limits or reminders. There are no tiers and no subscription. The provisional price is about US $7 or €6.99, with fair regional prices.

**Why:** Wolf: "I don't want to monetize the shit out of my most favorite open source project. But. I am paying Apple Developer costs. And I never asked for ST donations. This *might* be a semi-official way to utilize the big SillyTavern community to get actually something back, besides nice words."

**Replaced:** The several tiers recommended in [D03](#d03--free-functionality-with-optional-cosmetic-support-2026-12-17). Ranked supporters, public badges and votes that count more for supporters are also out.

**Current consequence:**
- The purchase supports Wolf's work on the iOS app and its distribution costs. The app says so before checkout and doesn't present it as a donation to SillyTavern's contributors.
- StoreKit on the device decides about the extras, and only about them. Connection, chat, full SillyTavern, notifications, accessibility and updates never ask for it. There is no account and no payment server.
- The app must pass its whole acceptance run without a purchase ([Development](DEVELOPMENT.md#acceptance-without-a-purchase)).
- Builds from source need no purchase and no private service ([D15](#d15--licensed-under-agpl-30-like-sillytavern-2026-12-17)).

**Open:** Final price and storefronts, extra tips, checkout wording, and how the extras look. The icons have [their own design room](https://github.com/Wolfsblvt/emergency-meeting/issues/1207).

**Sources:** [ratified return](https://github.com/Wolfsblvt/emergency-meeting/issues/1191#issuecomment-7877680035) of Wolf's co-design with Nyxara: "Yesss, I like this direction. :D Let's go with this."

## D23 — Features, news, roadmap and feedback are part of the free app (2026-12-20)

**Decision:** Settings gets four more free places:
- **Features & compatibility:** what works on the connected server. It comes from what the app and the server really report, with "unknown" where they don't.
- **What's New:** the app's release notes.
- **Roadmap & requests:** the project's public GitHub issues, readable without an account.
- **Send feedback:** a bug, an idea or a general message, as a public GitHub issue or privately. The user sees the text and where it goes before sending.

GitHub issues, with a project board over them if useful, are the only tracker.

**Why:** Wolf on the roadmap: "I want this to not duplicate what we have. So likely, we should build this into a GitHub board, or even the GitHub issues. People submitting issues through the app can do so either with their GitHub account, or potentially even anonymous through an GitHub app we build?"

**Rejected:** A roadmap or request list of the app's own, which would drift from GitHub. Feature percentages, and comparisons of paying and free users.

**Current consequence:** Diagnostics are off by default, chosen from a fixed list and shown before sending. Chats, characters, server addresses, credentials and raw logs are never attached automatically. The app contains no GitHub key.

**Open:** The board and its statuses, how people sign in to GitHub, who receives private feedback, and whether sending without a GitHub account is worth a small service. Creating such a GitHub App or service needs Wolf's go-ahead.

**Sources:** the same [ratified return](https://github.com/Wolfsblvt/emergency-meeting/issues/1191#issuecomment-7877680035).

## D24 — The character on the Duo's outer screen (2026-12-20)

**Decision:** An optional setting, off by default, shows the character and their expression on the outer screen while the iPhone Duo is open. It works through the camera, as other apps on the App Store do. Without camera access the rest of the app works as before.

**Why:** Wolf: "What, if we build a setting in the app, that shows the character/expression on the outer screen, while you are reading/writing?" And on apps that already do it: "we could do it too, with the same small "hack"."

**How it works:** iOS 27.1 shows an app's content on the outer screen beside the open one only while [a camera session runs](https://developer.apple.com/documentation/avfoundation/registering-a-camera-capture-accessory-on-iphone-duo) and the app fills the inner screen. [CalibReader](https://apps.apple.com/us/app/calibreader-epub-reader/id6777391511) runs the camera only to keep a book's cover outside. [Shelf Conscious](https://apps.apple.com/us/app/shelf-conscious/id6826926010) and [Actually Read](https://apps.apple.com/us/app/actually-read-focus-reader/id6796197302) show a cover and ask for the camera too.

**Risk:** Apple's engineers call camera use the only intended case and ask for [a visible camera preview](https://heynavid.com/blog/iphone-duo-outer-screen-camera-only/). These apps passed review, but Apple can change its mind. So nothing else in the app may depend on this setting.

**Current consequence:**
- The camera runs only while the setting is on and a chat fills the open screen. Nothing is recorded, saved or sent, and the microphone stays off. The setting says that it uses the camera.
- Other people can see the outer screen. It shows the character, never messages.
- A simulator has no camera. Battery use, warmth and the real behaviour need a test on a Duo.

**Open:** What the outer screen looks like, and where a small camera preview goes. Both go to Wolf as a rendered design.
