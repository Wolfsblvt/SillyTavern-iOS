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
- Native conveniences: attachments/media, voice and playback as the real ST flows allow, read-only cached material if it earns its privacy and recovery burden, more customization and selected native controls. The full view supplies everything not yet native.
- [Extension support](extension-support.md): extensions show their buttons and panels in the app without an app update. The SillyTavern parts are merged: [#6433](https://github.com/SillyTavern/SillyTavern/pull/6433) (popup events) and [#6434](https://github.com/SillyTavern/SillyTavern/pull/6434) (actions API). The app draws plain popups itself, shows extensions' buttons in its menus, and gives their panels a view of their own. Status lines, short texts an extension keeps in view, show below the header ([#6456](https://github.com/SillyTavern/SillyTavern/pull/6456), open). Authors have a [guide](extension-guide.md) with an example. Still open after that: more tests with widely used extensions.
- **Supporter purchase:** one optional, permanent purchase for extra icons, character colours and per-character style ([D22](DECISIONS.md)). Everything else stays free. Not built yet, and no store product exists.
- **Features & compatibility, What's New, Roadmap & requests and Send feedback** in Settings, all free, with GitHub as the only tracker ([D23](DECISIONS.md)). Not built yet. Their screens go to Wolf as rendered designs first.
- **The character on the Duo's outer screen while the phone is open:** Wolf's idea of 2026-12-20. iOS 27.1 lets an app use the outer screen beside the open one only while it films or takes photos ([Apple](https://developer.apple.com/documentation/swiftui/cameracaptureaccessory)). Until Apple opens it to other apps, a widget could show the character on the Home and Lock Screen, and [through StandBy](https://www.apple.com/newsroom/2026/09/apple-unveils-iphone-duo/) on the outer screen of a Duo standing like a tent. Not decided.
- Source publication is done (public since 2026-12-17, [D05](DECISIONS.md)); it does not imply an App Store release.

## Current standing

Wolf ratified the interactive [design mockup](design/README.md) on 2026-12-17. The first native tranche, steps 1 to 4 above, is implemented as a SwiftUI app with its Xcode project, unit tests and a macOS build route ([Development](DEVELOPMENT.md)). Its page adapter is exercised live against a test SillyTavern. Simulator evidence comes from the macOS runner. It targets iOS 18 and later ([D18](DECISIONS.md)).

The composer attaches photos and files, and group chats choose who answers next. Both go through SillyTavern's own send path. A character with expression sprites stands on the stage with the sprite SillyTavern's Character Expressions picks, and the plate names the expression. Search finds messages in every chat. The app shows and changes SillyTavern's persona locks, and asks when several personas are connected ([D19](DECISIONS.md)). A character card opened from Files or another app is imported by SillyTavern and shows its profile ([SillyTavern#6451](https://github.com/SillyTavern/SillyTavern/pull/6451)).

Eight small core changes the app needs went to SillyTavern as separate pull requests, and all are merged into `staging` since 2026-12-18 ([list](DEVELOPMENT.md#minimum-sillytavern)). The app's minimum SillyTavern version is the first release that contains all eight. The licence is AGPL-3.0 ([D15](DECISIONS.md)), and the source has been public since 2026-12-17 ([D05](DECISIONS.md)). The bundle identifier is provisional.

Still open:

- Step 5: reconnect and process recovery are built ([Architecture](ARCHITECTURE.md)) and their page side was exercised live against a test SillyTavern, including a server restart under an open chat. Long histories were measured on 2026-12-18 in desktop WebKit and Chromium: a chat of 5,000 messages opens at its end with the newest 100 (SillyTavern's own setting), loads older ones without losing the place, follows a reply, and answers in about the same time as a short one. Still open: simulator evidence for them, long histories on simulators and devices, and extension-rich fixtures.
- **Replies while the app is in the background.** Wolf made this a focus on 2026-12-18. Before, SillyTavern's server stopped the model when the page's connection closed: cut mid-reply in desktop WebKit and Chromium, the model stopped at once, and the part already written stayed in the page unsaved. Now the server can finish a reply and hand over the rest later ([SillyTavern#6439](https://github.com/SillyTavern/SillyTavern/pull/6439), open; off by default in browsers), and the app turns that on for its page ([Architecture](ARCHITECTURE.md#trust-and-lifecycle)). A reply that finished after iOS ended the page is there when the chat opens again ([#6441](https://github.com/SillyTavern/SillyTavern/pull/6441), open). Both were checked with the real page in WebKit and Chromium, through a cut connection and with a page that vanishes mid-reply; not yet on a device. On top of that the app says when a reply is ready or failed, without a push service ([D20](DECISIONS.md), [#6445](https://github.com/SillyTavern/SillyTavern/pull/6445), open). In a group, the next member's reply is asked for when iOS wakes the app for the one before ([Architecture](ARCHITECTURE.md#notifications)); the page's side was checked in WebKit and Chromium with connections cut. Simulator tests cover a reply that ends after iOS suspended the app, and a group with two such replies in a row; a device still has to show both.
- Physical devices, signing and TestFlight, through the Wolf Ops first-party lane, which has admitted the app.
- **Pictures in the background.** Making pictures works from **Add and open**, through SillyTavern's Image Generation, with its progress and a Stop button in the chat. A cut connection no longer loses a picture ([SillyTavern#6447](https://github.com/SillyTavern/SillyTavern/pull/6447), open), and neither does a page that iOS ends: the picture is there when the chat opens again ([SillyTavern#6448](https://github.com/SillyTavern/SillyTavern/pull/6448), open). So the app also says when a picture is ready. Checked with the real page in WebKit and Chromium. A simulator test covers the notification for a picture that takes longer than iOS lets the app run; a device still has to show it.
- Notifications that start outside the app's own replies, which need a push sender ([Architecture](ARCHITECTURE.md#notifications)).
- The supporter purchase and its looks, and the four new places in Settings (see above).
- Branding.

No store submission or notification service has happened.
