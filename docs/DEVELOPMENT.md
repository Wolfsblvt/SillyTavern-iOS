# Development

## Meaning

This guide is the development entry point for the app. It explains how the code is laid out, how to build and test it, and how to run it against a disposable SillyTavern with synthetic data. It also covers how the design mockup is opened. It describes the commands that exist, not planned tooling.

## What you need

- **To build and test:** macOS with Xcode 26. Nobody on the project owns a Mac, so builds run on GitHub-hosted `macos-26` runners ([D17](DECISIONS.md)). The app targets iOS and iPadOS 18 and later.
- **To work on the page adapter and test fixtures:** Node.js and a SillyTavern checkout. This works on any host.

## Build and test

The one root command builds the app without signing and runs its tests on the newest available iPhone simulator. It then installs and launches the built app and takes a screenshot of its first screen:

```sh
./scripts/ci-ios.sh
```

Results land in `artifacts/test/`: the `.xcresult` bundle, the build log and `launch.png`. Set `ST_SERVER_URL=http://…` and the launched app connects to that SillyTavern before the screenshot.

Without a Mac, dispatch the same script on GitHub's macOS runner and wait for it:

```powershell
gh workflow run ios.yml --ref <branch>
```

```powershell
gh run watch --exit-status
```

The run keeps `artifacts/test/` as the `ios-test-results` artifact for seven days. While the repository is private, every macOS minute is billed: batch changes into one run, don't dispatch speculatively, and report each run's minutes in the owning Plan room. The workflow never signs the app or delivers it to a device. That belongs to the Wolf Ops signing lane.

A development launch argument connects the app at startup when no server is saved yet: `-STServerURL http://127.0.0.1:8000`.

## Layout

| Path | Holds |
| --- | --- |
| `SillyTavern/App` | Entry point, app model, app settings, navigation, root view |
| `SillyTavern/Server` | Server addresses, saved servers, Keychain credentials |
| `SillyTavern/Runtime` | The retained WebKit page, its bridge, the page adapter (`companion.js`, `companion.css`), dialogs and image loading |
| `SillyTavern/Theme` | Reading SillyTavern's theme and the palette the native views draw with |
| `SillyTavern/Views` | Connect, home and library, profile, conversation, full SillyTavern and settings |
| `SillyTavern/Fonts` | Noto Sans, the font SillyTavern uses, under the SIL Open Font License |
| `SillyTavernTests` | Swift Testing unit tests |
| `testing/fixtures` | Synthetic SillyTavern content and a mock model for live testing |
| `scripts` | The build script and the font conversion |

Xcode uses synchronized folders, so a new file under `SillyTavern/` or `SillyTavernTests/` joins its target without a project edit. Resources are copied flat into the app bundle. Every text file is LF ([.gitattributes](../.gitattributes)). The Xcode project and the scheme are checked in; `xcuserdata` is not.

## Run against a test SillyTavern

Use a disposable SillyTavern instance with synthetic content, never a real one with personal chats.

1. Start a SillyTavern checkout that contains the core changes the app needs (see [minimum SillyTavern](#minimum-sillytavern)), for example `node server.js --port 8011 --listen false --browserLaunchEnabled false`.
2. Seed it with invented characters, groups, chats, swipes and rich content: `ST_BASE=http://127.0.0.1:8011 node testing/fixtures/seed.mjs`.
3. For generation without a provider or key, start the mock model with `node testing/fixtures/mock-llm.mjs`. It serves an OpenAI-compatible endpoint at `http://127.0.0.1:8124/v1`. In SillyTavern, choose Chat Completion, the Custom source, that URL and the model `mock-storyteller-1`.

The page adapter can be exercised in any browser against that instance, without the app. Serve `companion.js` and `companion.css` from the instance, evaluate the script in the page, and stub `webkit.messageHandlers.stCompanion` to collect the events. Then call `window.STCompanion.call(method, args)`. Every call resolves to a JSON string `{ ok, value }` or `{ ok: false, error }`.

## Minimum SillyTavern

The adapter checks for the core APIs it relies on. When they are missing, the app says that the server's SillyTavern is too old and names what is missing. The app needs:

- `getContext().sendChatInput` and `getContext().isGenerating` ([SillyTavern#6394](https://github.com/SillyTavern/SillyTavern/pull/6394))
- the `THEME_UPDATED` event ([SillyTavern#6395](https://github.com/SillyTavern/SillyTavern/pull/6395))
- the `BACKGROUND_CHANGED` event ([SillyTavern#6396](https://github.com/SillyTavern/SillyTavern/pull/6396))

All three are open upstream. Until a SillyTavern release contains them, testing uses a local checkout of `staging` with those branches merged. The minimum supported version is the first release that ships all three ([D16](DECISIONS.md)).

## Fonts

`SillyTavern/Fonts` holds Noto Sans Regular, Italic, SemiBold, SemiBoldItalic, Bold and BoldItalic. They are converted from the WOFF files SillyTavern ships, with `node scripts/fonts-from-sillytavern.mjs <SillyTavern checkout>`. Noto Sans is under the SIL Open Font License 1.1, whose text sits beside the fonts.

## Open the design mockup

The [ratified design](design/README.md) runs in any current browser through a tiny static server, with nothing to install:

```powershell
node docs/design/mockup/serve.mjs
```

Then open http://127.0.0.1:8130/. An optional first argument changes the port. The mockup is the design reference, not app source.

## Verification standing

The unit tests cover server addresses, theme colour parsing, navigation and app settings. The page adapter has been exercised live against the integration SillyTavern in a browser, with synthetic content and the mock model. Rendering, layout, keyboard, scrolling and lifecycle on simulators are checked through the macOS run and its screenshots. Physical-device evidence waits for the signing lane. Record what was tested, against which SillyTavern revision and OS, and which claims remain unobserved.
