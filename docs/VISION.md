# Product Vision

## Meaning

This is the durable, forward-looking product vision for SillyTavern-iOS, the native companion for a user-hosted SillyTavern instance. It preserves the founding experience, product principles and long-term scope; it is not an implementation queue. Status: Provisional canonical wording, authored by Nyxara from Wolf's directly selected direction on 2026-12-17.

## Origin

Wolf, SillyTavern's active maintainer, wanted the conversations on his hosted instance to feel as convenient on his iPhone as Telegram or WhatsApp, without turning ST into a separate product or duplicating its frontend. Wolf and Nyxara explored the server endpoints, the actual frontend generation and rendering pipeline, and a native companion built around the existing runtime. The founding correction was decisive: Generate(), World Info, macros, STscript and extensions are not a second engine to rebuild. They are the reason to use the real SillyTavern runtime.

Wolf's selected direction: “The main experience is just the chatting, for the first prototype. For everything else, you always get the option to just render the full default ST as given into the app itself.” This is about comfort and continuity, not stripping SillyTavern down. The repository was created by Wolf as Wolfsblvt/SillyTavern-iOS.

## The experience

Open the app and see familiar characters and conversations, not a configuration console. Pick up where a story left off, choose the perfect continuation, write, regenerate, swipe, edit, branch and return tomorrow. Characters feel like contacts; their separate histories remain intact. Group chats are first-class. Read flowing prose or chat bubbles with the visual rhythm you prefer, complete with the message formatting and extension behavior the original frontend actually provides.

On iPhone, the experience is a focused messaging app; on wider iPhones/foldables and iPad, the list and conversation comfortably coexist. Real native navigation, controls, composer, accessibility and system behavior are part of the promise. Full SillyTavern is one tap away, in the same live session, whenever deeper configuration or a custom extension needs its original interface.

The instance is the user's instance: their existing cards, lore, personas, API connections, messages, settings and provider credentials. No obligatory cloud, separate account, model-provider zoo, data migration, import/export ritual, or duplicate chat store. User control and private conversations are core values.

## The destination

- A genuinely native SwiftUI messaging companion for iPhone and iPad, with a web-rendered transcript where compatibility requires it and a permanent integrated full-ST mode.
- Shared behavior with the actual SillyTavern frontend runtime, including generation, World Info, macros, STscript, Quick Replies, presets, personas, regex, message formatting and third-party extension capabilities where WebKit permits. Native coverage is deliberately progressive; the original interface remains available, not an inferior fallback.
- Resumable access to exactly the same hosted instance and chats from desktop and mobile, with honest multi-client and background lifecycle behavior.
- Mobile-native convenience where it matters: share-sheet card import, attachments, speech input and audio where ST supports them, notification settings and remote notifications that can bring the user to the right conversation.
- An independent, semi-official open-source project collaborating with SillyTavern upstream. All functional capabilities are free, including access to the full ST interface. The repository and buildable source become public after the initial baseline and publication checks. No change to SillyTavern's existing free/open-source posture.
- An optional one-time supporter program in the official iOS distribution can celebrate the people supporting development with cosmetic app icons and extra curated appearances; no functional advantages, ads, subscription pressure, reduced performance, inferior free styling, or closed source needed to make the offer work.

## What this is not

Not a new chatbot backend, a generic chat model frontend, a WebView-only launcher, a forked/reimplemented ST engine, or a monetized replacement for SillyTavern. No invented provider portability layer or plan to native-port every obscure settings panel. A web-rendered transcript does not make the genuinely native shell and interactions less valuable.

## Evaluative lens

A successful product lets someone with a working ST instance spend an evening chatting comfortably without configuring a second system, then open the full existing interface at the same point when needed. It feels designed for iOS without losing the living capabilities of ST. When native polish and faithful behavior conflict, seek a hybrid that preserves both, and make any real compatibility limit honest rather than silently dropping it.
