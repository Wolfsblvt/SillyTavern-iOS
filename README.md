# SillyTavern for iOS

![Status: first tranche in development](https://img.shields.io/badge/status-first%20tranche%20in%20development-blue)
![Platform: iOS and iPadOS](https://img.shields.io/badge/platform-iOS%20%26%20iPadOS-lightgrey)

A native SwiftUI companion for the SillyTavern you already use.

Open your existing characters and chats from an interface that feels like a messaging app, with the original SillyTavern runtime and full web interface always within reach. The goal is to make the everyday experience comfortable on iPhone and iPad while preserving the original generation, lorebooks, scripts, formatting, extensions and settings—without building a second SillyTavern.

## Where to begin

This private repository holds the app's first tranche, its documentation and the ratified design. It builds and runs on the iOS simulator through a GitHub macOS runner; there is no signed or installable build yet. Source is intended to become public after the initial baseline is ready; full functional use and independently built versions are intended to be free. Optional supporter cosmetics may be offered in the official distribution.

- [Product vision](docs/VISION.md) — why this companion exists.
- [Current direction](docs/DIRECTION.md) — the first useful app and subsequent capabilities.
- [Design](docs/design/README.md) — the ratified app design and its interactive mockup.
- [Architecture](docs/ARCHITECTURE.md) — native shell, real WebKit runtime, shared chat data, and notifications.
- [Development](docs/DEVELOPMENT.md) — build, test and run against a test SillyTavern.

You will need an existing SillyTavern instance for the app's intended use. [SillyTavern](https://github.com/SillyTavern/SillyTavern) remains a separate free and open-source project. This companion does not contain its server or replace its frontend engine.

## License and availability

SillyTavern for iOS is licensed under the [GNU Affero General Public License v3.0](LICENSE), the same licence as SillyTavern. The repository stays private until the first buildable baseline is ready, and then becomes public with a free build path. The project's intended association and naming are subject to truthful release metadata.
