# Project Map

## Meaning

This document orients a new contributor to the repository's current durable structure: the documents, the app and its tests. It does not create modules or active Work by describing them.

- [README](../README.md): brief project entrance and current availability.
- [AGENTS.md](../AGENTS.md): repository-specific boundaries and current command entrance.
- [VISION.md](VISION.md): founding product meaning and destination.
- [DIRECTION.md](DIRECTION.md): initial current orientation while workplace owns the implementation plan.
- [ARCHITECTURE.md](ARCHITECTURE.md): runtime, bridge, rendering, trust and notifications.
- [extension-support.md](extension-support.md): how SillyTavern extensions fare in the app, and the layer that supports them.
- [extension-guide.md](extension-guide.md): for authors of extensions, with the example in `examples/story-journal/`.
- [DECISIONS.md](DECISIONS.md): consequential decisions and unresolved specifics.
- [DESIGN.md](DESIGN.md): the accepted visual system, in the portable DESIGN.md format.
- [design/](design/README.md): the ratified app design: the experience, the implementation handoff, and `design/mockup/`, the interactive reference with its own small preview server. The mockup is a design artifact, not app source.
- [DEVELOPMENT.md](DEVELOPMENT.md): build, test, live testing against SillyTavern, minimum SillyTavern and fonts.

The app:

- `SillyTavern.xcodeproj`: the Xcode project and its shared scheme, with synchronized folders.
- `SillyTavern/`: the SwiftUI app. `App` (entry, model, settings, navigation), `Server` (addresses, saved servers, credentials), `Runtime` (the retained WebKit page, its bridge and the page adapter `companion.js` / `companion.css`), `Theme` (SillyTavern's theme and the native palette), `Views` and `Fonts`. [Development](DEVELOPMENT.md#layout) has the details.
- `SillyTavernTests/`: Swift Testing unit tests.
- `Config/Info.plist`: the app's Info.plist.
- `examples/story-journal/`: a small SillyTavern extension, the example of the guide. The simulator tests use it too.
- `testing/fixtures/`: synthetic SillyTavern content and a mock model for live testing.
- `scripts/`: `ci-ios.sh`, the test command; `build-unsigned-ipa.sh`, the unsigned device build the Wolf Ops lane signs; and the font conversion.
- `.github/workflows/ios.yml`: the macOS build and test, on every pull request and push to `main`. `.github/dependabot.yml` keeps its pinned actions current.

Core SillyTavern changes belong in SillyTavern's own repository, as small pull requests against `staging` ([D16](DECISIONS.md)). An operated notification sender, if chosen, requires its own coherent ownership and deployment decision.
