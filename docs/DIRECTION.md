# Current Direction

## Meaning

Temporary Git-carried orientation for the initial project bootstrap. The complete implementation plan, active Work, custody and Returns belong in the private shared workplace; this file records near-term product direction without turning the repository into another work register. Update or retire this carrier when its role is superseded.

## First coherent result

Deliver a real, installable iPhone/iPad companion that connects to an existing supported ST instance and supports an ordinary evening of chatting. It is not a read-only API demonstration. The original web UI is always reachable in the same session.

1. Establish a conventional SwiftUI application, a retained WebKit runtime and tightly scoped native/JavaScript bridge. Verify against a real test instance before making compatibility claims.
2. Build onboarding/connection, recent conversations, character/group library, per-character history and new conversation, native navigation and composer, rich transcript, streaming and normal message operations. Include search, avatars and clear loading/error/empty states where meaningful.
3. Make embedded full-ST and companion presentation modes reversible without creating a second session or reloading for every switch; preserve the real message pipeline and normal extension hooks.
4. Build the [ratified design](design/README.md): the look drawn from the user's SillyTavern theme (with the optional iOS look), free appearance and reading settings, and the adaptive iPhone, Duo and iPad layouts. The interactive mockup is the reference; changes to its experience return to Wolf.
5. Exercise reconnect/resume, WebKit process recovery, scroll/keyboard, long histories, sanitization and extension-rich card fixtures. Verify the supported baseline across current ST, devices and relevant auth modes. No fabricated background generation, multi-device protection or extension parity claims.

## Following coherent capabilities

- Mobile notifications: coordinate bounded upstream ST changes with the core repository's conventions and backwards compatibility; design app registration, event semantics, notification preferences, privacy, routing to chats and APNs sender/auth separately. Ordinary local chat remains useful while upstream work proceeds.
- Native conveniences: share sheet card import, attachments/media, voice and playback as the real ST flows allow, read-only cached material if it earns its privacy and recovery burden, more customization and selected native controls. The full view supplies everything not yet native.
- Optional StoreKit supporter tiers, cosmetic alternative icons and curated styles; all baseline capabilities, system-native appearance and ordinary accessibility/customization remain free. See Vision and Decisions for the funding boundary. No pricing, store products or purchase effects yet.
- Publish source after the initial baseline/scaffolding is ready and the exact private tree is ready for public disclosure; qualify license, naming, credentials, fixtures, onboarding and the free build path. Source publication does not imply an App Store release.

## Current standing

The repository holds documentation and the ratified app design: Wolf ratified the interactive [design mockup](design/README.md) on 2026-12-17, so implementation and scaffolding can start from it. No app code exists. Swift package/project structure, build commands, test routes, supported OS floor, minimum ST version, official bundle ID, signing route, branding, final license and push infrastructure are not yet established. Local implementation should select the newest useful supported platform APIs and justify any compatibility floor against actual devices/users, rather than inventing one in prose. No upstream change, store submission, notification service or publication has happened.
