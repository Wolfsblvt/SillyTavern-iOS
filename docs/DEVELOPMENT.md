# Development

## Meaning

This guide is the development entry point for the app. It explains how the code is laid out, how to build and test it, and how to run it against a disposable SillyTavern with synthetic data. It also covers how the design mockup is opened. It describes the commands that exist, not planned tooling.

## What you need

- **To build and test:** macOS with Xcode 27. Nobody on the project owns a Mac, so builds run on GitHub-hosted `xcode-27` runners ([D17](DECISIONS.md)). Xcode 27 is needed for the iPhone Duo, which gives its inner display only to apps built with the iOS 27.1 SDK or later. The app targets iOS and iPadOS 18 and later.
- **To work on the page adapter and test fixtures:** Node.js and a SillyTavern checkout. This works on any host.

## Build and test

The one root command builds the app without signing and runs its unit and UI tests on the iPhone Duo simulator (or the newest iPhone), then on the newest iPad Pro. `phone` or `pad` as its argument runs only that one:

```sh
./scripts/ci-ios.sh
```

Results land in `artifacts/test/`: the `.xcresult` bundle, the build log and the UI tests' screenshots in `screenshots/`. With `ST_OLD_SERVER_URL` set to a SillyTavern that is too old for the app, they check that the app says so and that full SillyTavern works there. With `ST_SERVER_URL` set to a test SillyTavern, they check that the transcript follows a large iOS text size and that a failed reply can be tried again, and run the connected journey on each device in turn: the server's chats, a conversation, a sent message and its streamed reply in SillyTavern's transcript, then full SillyTavern and back on the same page, a group chat where Who answers next picks a member, a character card file that opens with the app and is imported, and a reply, a group's two replies and a picture that end while the app is in the background. The mock model takes its time for messages with "take your time" (100 seconds) or "take a minute", and refuses "turn me down" every other time. On an iPhone Duo they also open it with a chat on screen, turn it and close it again. Neither XCTest nor `simctl` can do that, so the script runs [`testing/simulator/pose.py`](../testing/simulator/pose.py) beside them, which posts the private event of Xcode's own hinge control; an Xcode update can break it. Without a test SillyTavern they check only the connect screen. To get that SillyTavern on a Mac, run `./testing/fixtures/serve-sillytavern.sh` first: it clones SillyTavern with the [core changes the app needs](#minimum-sillytavern) into a temporary folder, prepares it with `prepare-sillytavern.mjs`, starts it on port 8011 with the mock model and seeds the synthetic content.

Without a Mac, the [`ios.yml`](../.github/workflows/ios.yml) workflow does both on GitHub's macOS runners, with one runner for the iPhone and one for the iPad, for every pull request and every push to `main`. Changes only to `docs/` or Markdown files don't start it. To run it on a branch without a pull request:

```powershell
gh workflow run ios.yml --ref <branch>
```

```powershell
gh run watch --exit-status
```

The run keeps `artifacts/test/` as the artifacts `ios-test-results-phone` and `ios-test-results-pad` for seven days. When a test fails, its log also shows the test SillyTavern's last messages. The repository is public, so runs are free.

## Device builds

`./scripts/build-unsigned-ipa.sh` builds the Release app for devices without signing and packs it as `artifacts/ipa/SillyTavern-unsigned.ipa`. It checks what the signer and TestFlight expect: one app with no extensions, the bundle ID `com.wolfsblvt.sillytavern`, the build number, the privacy manifest and the export-compliance answer. `BUILD_NUMBER` sets the build number; each signed build has to be newer than the last.

The workflow's `device` job runs it with the run number as the build number and keeps the IPA as the `sillytavern-unsigned` artifact for seven days, with its SHA-256 in the run summary. The [Wolf Ops first-party signing lane](https://github.com/Wolfsblvt/wolf-ops/blob/main/services/ios-install/README.md#wolfs-own-apps) fetches that artifact from a successful run, signs it for Wolf's registered devices and publishes it to his install page, as it does for Foldfinch. TestFlight goes through the same lane. This repository holds nothing signing-related and never delivers to a device.

A development launch argument connects the app at startup, whatever server was open last: `-STServerURL http://127.0.0.1:8000`.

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
| `SillyTavernUITests` | The XCTest UI journey on a simulator |
| `testing/fixtures` | Synthetic SillyTavern content, a mock model, and the scripts that prepare and start a disposable SillyTavern |
| `scripts` | The test and device build scripts and the font conversion |

Xcode uses synchronized folders, so a new file under `SillyTavern/` or `SillyTavernTests/` joins its target without a project edit. Resources are copied flat into the app bundle. Every text file is LF ([.gitattributes](../.gitattributes)). The Xcode project and the scheme are checked in; `xcuserdata` is not.

## Run against a test SillyTavern

Use a disposable SillyTavern instance with synthetic content, never a real one with personal chats.

On macOS or Linux, `./testing/fixtures/serve-sillytavern.sh` does all of this in one step. By hand, on any host:

1. Take a fresh SillyTavern checkout that contains the core changes the app needs (see [minimum SillyTavern](#minimum-sillytavern)). Before its first start, `node testing/fixtures/prepare-sillytavern.mjs <checkout>` skips the first-run persona prompt and points Chat Completion at the mock model.
2. Start it, for example `node server.js --port 8011 --listen false --browserLaunchEnabled false`.
3. Seed it with invented characters, groups, chats, swipes and rich content: `ST_BASE=http://127.0.0.1:8011 node testing/fixtures/seed.mjs`.
4. For generation without a provider or key, start the mock model with `node testing/fixtures/mock-llm.mjs`. It serves an OpenAI-compatible endpoint at `http://127.0.0.1:8124/v1` with the model `mock-storyteller-1`. Without the prepare step, choose Chat Completion, the Custom source, that URL and that model in SillyTavern.

The page adapter can be exercised in any browser against that instance, without the app. Serve `companion.js` and `companion.css` from the instance, evaluate the script in the page, and stub `webkit.messageHandlers.stCompanion` to collect the events. Then call `window.STCompanion.call(method, args)`. Every call resolves to a JSON string `{ ok, value }` or `{ ok: false, error }`.

## Minimum SillyTavern

The adapter checks for the core APIs it relies on. When they are missing, the app says that the server's SillyTavern is too old, names what is missing, and offers full SillyTavern instead. In that case the page does everything itself, also what the app would take over on a newer server, such as popups. An error while the app's own screens start leads to the same offer, but says that it was an error. The workflow starts the release named in `ST_OLD` as a second server, and a UI test checks this against it. The app needs:

- `getContext().chatInput` and `getContext().isGenerating`, for sending and for the composer's attachments ([SillyTavern#6394](https://github.com/SillyTavern/SillyTavern/pull/6394), [#6408](https://github.com/SillyTavern/SillyTavern/pull/6408))
- the `THEME_UPDATED` event ([SillyTavern#6395](https://github.com/SillyTavern/SillyTavern/pull/6395))
- the `BACKGROUND_CHANGED` event ([SillyTavern#6396](https://github.com/SillyTavern/SillyTavern/pull/6396))
- the `forceChId` option of `chatInput.send`, for Who answers next in group chats ([SillyTavern#6409](https://github.com/SillyTavern/SillyTavern/pull/6409)). The adapter can't detect it; an older SillyTavern ignores the choice and uses the group's reply order.
- the `EXPRESSION_UPDATED` event of Character Expressions, for sprites on the stage ([SillyTavern#6410](https://github.com/SillyTavern/SillyTavern/pull/6410)). Without it the stage shows the card art and the page keeps SillyTavern's own sprite.
- the `all` option of `/api/chats/search`, for finding messages in every chat ([SillyTavern#6428](https://github.com/SillyTavern/SillyTavern/pull/6428)). An older SillyTavern answers with no matches, so search finds names only.
- the `PERSONA_LOCK_CHANGED` and `PERSONA_SELECTION_REQUESTED` events and the exported `getPersonaStates`, for persona locks and the question which persona to use ([SillyTavern#6430](https://github.com/SillyTavern/SillyTavern/pull/6430)). Without them the app only switches personas, and SillyTavern asks with its own popup.

All eight are merged into SillyTavern's `staging` and planned for 1.20.0; none is in a release yet. Native popups also use the `POPUP_OPENED` and `POPUP_CLOSED` events of [SillyTavern#6433](https://github.com/SillyTavern/SillyTavern/pull/6433), merged since; without them the page shows its popups itself. Rows for extensions' buttons use `getContext().actions` of [SillyTavern#6434](https://github.com/SillyTavern/SillyTavern/pull/6434), merged as well; without it the menus have only the app's own rows. Replies that go on after the app was in the background use `getContext().overrideReplyRecovery` of [SillyTavern#6439](https://github.com/SillyTavern/SillyTavern/pull/6439), and, for a page that iOS ended, [#6441](https://github.com/SillyTavern/SillyTavern/pull/6441), both open; without them the server stops a reply when the page's connection drops, as before. Notifications about finished replies use `getContext().getPendingReplies` of [#6445](https://github.com/SillyTavern/SillyTavern/pull/6445), open as well; without it the app sends none. Generated pictures survive a lost connection with [#6447](https://github.com/SillyTavern/SillyTavern/pull/6447), and the end of the page with [#6448](https://github.com/SillyTavern/SillyTavern/pull/6448), which also makes their notification possible; both are open, and without them pictures are lost, as in a browser. Opening a character card with the app uses `getContext().characterCards` of [#6451](https://github.com/SillyTavern/SillyTavern/pull/6451), merged; without it the app says that this SillyTavern is too old for it. [#6452](https://github.com/SillyTavern/SillyTavern/pull/6452), merged too, keeps all buttons of a popup on a phone's screen, as in the question which tags to import with a card. Status lines below the header use `getContext().statusLines` of [#6456](https://github.com/SillyTavern/SillyTavern/pull/6456), open; without it there are none. A failed reply is shown in the chat, with its reason, through the `GENERATION_FAILED` event of [#6473](https://github.com/SillyTavern/SillyTavern/pull/6473), open; without it SillyTavern's own short message says so, and the dock still offers to get the reply. The workflow tests `staging` with these pull requests merged in: `ST_BRANCHES` takes open core pull requests as `staging pull/<number>/head`. The minimum supported version is the first release that ships the first eight ([D16](DECISIONS.md)).

The fixture gives Mirelle Vance three generated sprites, and the prepared settings set Character Expressions' fallback expression to `joy`, since the test instance has no classifier. They also add two personas, Sam and Ser Halden, both connected to Kestrel, so opening Kestrel's chat asks which one to use. A small test extension ([`test-extension`](../testing/fixtures/test-extension/index.js)) builds a button row, a menu, a window and a bar on the page by hand. Its entry "Keep in view" adds two status lines. The example of the [guide for extension authors](extension-guide.md), [`story-journal`](../examples/story-journal/index.js), is installed as well.

## Acceptance without a purchase

The supporter purchase isn't built yet ([D22](DECISIONS.md)). The build that adds it must pass the app's full test run in each of these states:

- nothing was ever bought
- the App Store is unreachable, or has no products
- a purchase was cancelled or is pending
- a purchase was refunded, or restoring it failed

In every state these work as before: connecting, chatting, full SillyTavern, notifications, text sizes and other accessibility settings, themes, and updates of the app. Only the supporter looks fall back to the standard ones. A build from source passes the same run without any store setup.

## Fonts

`SillyTavern/Fonts` holds Noto Sans Regular, Italic, SemiBold, SemiBoldItalic, Bold and BoldItalic. They are converted from the WOFF files SillyTavern ships, with `node scripts/fonts-from-sillytavern.mjs <SillyTavern checkout>`. Noto Sans is under the SIL Open Font License 1.1, whose text sits beside the fonts.

## Open the design mockup

The [ratified design](design/README.md) runs in any current browser through a tiny static server, with nothing to install:

```powershell
node docs/design/mockup/serve.mjs
```

Then open http://127.0.0.1:8130/. An optional first argument changes the port. The mockup is the design reference, not app source.

## Verification standing

The test script lets a freshly booted simulator settle before it tests, for up to 12 minutes. iOS renders widgets and wallpapers on its first start, and with a load in the hundreds even opening a chat timed out. On a CI machine it also turns off logging (`diagnosticd`) and Spotlight, which used more of the processor than the app did, and starts the app once before the tests. The run prints the highest load, and after a failure all of it.

The unit tests cover server addresses, theme colour parsing, navigation and app settings. The page adapter has been exercised live against the integration SillyTavern in a browser, with synthetic content and the mock model. Rendering, layout, keyboard, scrolling and lifecycle on simulators are checked through the macOS run and its screenshots. Physical-device evidence waits for the signing lane. Record what was tested, against which SillyTavern revision and OS, and which claims remain unobserved.
