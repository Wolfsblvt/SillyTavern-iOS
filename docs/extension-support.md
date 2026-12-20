# Extension support

## Meaning

This document says how SillyTavern extensions fare in the app today, and how the app will support them without an app update for each one. Authors find what to do in the [guide](extension-guide.md). Wolf set the direction on 2026-12-18 and had the two SillyTavern parts built the same day: the popup events ([#6433](https://github.com/SillyTavern/SillyTavern/pull/6433)) and the actions API ([#6434](https://github.com/SillyTavern/SillyTavern/pull/6434)), both merged into `staging`. The app side uses both: native popups, rows for extensions' buttons with submenus, and a view for their panels. The page side of this is checked in desktop WebKit and Chromium; [Development](DEVELOPMENT.md) says what the simulator tests cover.

Wolf: "SillyTavern thrives on the ecosystem of extensions. That means people use tons of them. Some will work out of the gate with the app. Some might not. We should build an API/connector layer for extensions to work with the iOS app, without us having to update the iOS app itself."

## Today

The app runs the real SillyTavern page, so extensions load and run as they do in a browser. Native parts replace some of SillyTavern's controls. What an extension adds to those is drawn by the app, where SillyTavern can list it. Checked on 2026-12-18 in the companion view (WebKit on a desktop, not a device) with a pretend extension, SillyTavern's built-in extensions and six of Wolf's: Dialogue Colors, Greeting Tools, Nicknames, Nihongo Helper, Pronouns and Silly Sim Tracker. All six load without page errors.

| What an extension adds | In the conversation view |
| --- | --- |
| Macros, slash commands | Work, and appear in the native composer's suggestions |
| Changes to messages: rendering, buttons and panels inside them | Work, because the transcript is SillyTavern's own |
| Popups | Plain ones are drawn by the app, the others by the page, on any screen of the app (needs [#6433](https://github.com/SillyTavern/SillyTavern/pull/6433)) |
| Short messages | Appear between the native header and the composer |
| The text in the chat box | Quick Replies, commands and extensions read and write the app's draft |
| Windows an extension puts straight on the page | Fill the area below a title bar of the app if a button in the app opened them. Anything else floating there appears, but can end up under native controls |
| Prompt interceptors, function tools | Not affected by the view, not tested separately |
| Events | Arrive as in a browser. Until 2026-12-18 `GENERATION_ENDED` didn't, because SillyTavern reads it off its Stop button, which the app had taken out of the layout; the button now keeps its layout and stays invisible |
| Entries in the wand menu, buttons beside or below the input | Rows in **Attachments and tools** (needs [#6434](https://github.com/SillyTavern/SillyTavern/pull/6434)). SillyTavern's own extensions are among them: Generate Image, Caption, Gallery, TTS, Translate, Token Counter, Data Bank |
| Buttons on a message (the "…" menu) | Rows in the native message menu (needs [#6434](https://github.com/SillyTavern/SillyTavern/pull/6434)) |
| Movable panels | Fill the area below a title bar of the app, however they were opened |
| A bar above the chat, such as Top Info Bar's | **Hidden** |
| A short text it wants to keep in view | On a line below the header, see [Status lines](#status-lines) (needs [#6456](https://github.com/SillyTavern/SillyTavern/pull/6456)) |
| Drawers in the top bar, settings | In full SillyTavern. A button that opens a drawer takes the user there |

Full SillyTavern always has everything.

## Popups come first

SillyTavern core and its extensions ask almost everything through popups, and all of them go through one `Popup` class with a type, buttons, declared inputs and one result. Wolf, who reworked that engine, suggested on 2026-12-18 building them natively on it.

- **What the popup declares decides first.** Its type, buttons, default answer, declared inputs, rows, placeholder, alignment and size are drawn natively. A transparent or crop popup is always the page's.
- **Native:** a confirm, input or text popup whose content is plain text becomes a dialog of the app with its title, text, buttons, input field and declared extra inputs. A labelled checkbox in the text counts as an input, as when deleting a character. In core, confirm and input make up roughly seven of ten popup calls, though not all of those have plain content.
- **The page's own popup:** anything with live content, such as a form, a list to click, an image or the crop tool. The app doesn't rebuild it. It stays between the native header and composer. When no screen shows the page, or a sheet covers it, the page's popup comes to the front by itself, with a Close button of the app.
- **When in doubt, the page's own popup.** An extension may fill or change a popup after it opens, so the app reads it again on every change and hands it to the page as soon as it is no longer plain. The buttons of `/buttons` sit inside the content, so that popup is the page's too.

Either kind comes to the front wherever the user is, including the chat list.

Checked on 2026-12-18 against SillyTavern's engine in WebKit: a script outside the popup can read its title, text, buttons and declared inputs, fill the fields and answer it. The caller gets the same result as from a tap, and a popup that refuses to close stays open.

[#6433](https://github.com/SillyTavern/SillyTavern/pull/6433) adds the events `POPUP_OPENED` and `POPUP_CLOSED`, which pass the `Popup` itself. There is no event for content that changes while a popup is open; the app has to watch the popup's element for that. The loading overlay is a popup too and is left out. With a SillyTavern without these events, the page shows all its popups itself, and one that opens outside a chat waits there. The older `callPopup` has its own dialog and stays on the page.

## The layer

**SillyTavern describes its actions, and the app draws what it is told.** The knowledge of where extensions put their buttons lives in SillyTavern core, next to the menus themselves. It must not live in the app: a list of page elements there would break with every layout change and need an app update, which is what this layer is meant to avoid.

### One list of actions

[#6434](https://github.com/SillyTavern/SillyTavern/pull/6434) adds a group to the context, in the style of `chatInput` and `swipe`:

```js
const { actions } = SillyTavern.getContext();

// Extensions: declare once, and SillyTavern and the app both show it
const action = actions.register('my-extension:summarize', {
    place: 'message', // or 'wand', 'input'
    label: 'Summarize',
    icon: 'fa-list',
    run: ({ messageId }) => summarize(messageId),
});
action.unregister();

// Interfaces such as the app: read and run
actions.list('message', { messageId }); // [{ id, label, icon, element, run }]
```

`register` puts an ordinary SillyTavern button in its place, and `list` reads the buttons that are there. So it also returns what extensions added the old way, by editing the page, with `id` set to `null`. **Existing extensions work unchanged**, and authors gain from moving over because their action then survives layout changes.

What it leaves to the app:

- SillyTavern's own message buttons, such as Copy, are in the list too. The app has to skip those its native menu already has.
- It doesn't say what a tap opened. The app sees that from the page, as the prototype did.
- There is no event when the list changes. The app reads it when a menu opens.

The icons are drawn by the page, as images, because an extension can use any icon of the page's icon font. The app needs no table of icons.

### What a tap leads to

Many entries don't finish with the tap. These are the cases found in real extensions:

| What opens | Example | In the app |
| --- | --- | --- |
| Nothing visible, or a short message | Narrate, Translate | The menu closes |
| A popup | Data Bank, Token Counter, swipe history | The popup rules above |
| More entries | Generate Image's seven choices, Nihongo Helper's four tools, Guided Generations' own menus | A native submenu |
| A window straight on the page | Guided Generations' Edit Intros and Corrections | The panel view |
| A movable panel | Gallery | The panel view |
| A file picker | Generate Caption, Embed file or image | The menu closes first, then the picker opens, because iOS can't present it over a closing sheet |
| A drawer of SillyTavern | None of the six | Full SillyTavern, with that drawer open |

The app waits up to 0.3 seconds to see which it is, then closes its sheet. A panel or popup that takes longer still comes up when it opens, and so does a menu, a window or a drawer within another three seconds. More entries in the wand menu itself count only in the first 0.3 seconds, since later ones need not belong to the button.

### The panel view

A panel stays in the page, because its content is alive there and can't move to another view. The app takes its composer away, gives the panel the whole area below a native title bar with **Done**, and returns to the chat afterwards. Done uses the panel's own close button. When one panel opens another, such as a picture from the Gallery, closing it leads back to the first. Opening another chat closes them. Panels left open in full SillyTavern stay there.

It works for everything in SillyTavern's layer for movable panels, including its own, such as Author's Note. Settings blocks and a bar above the chat could use the same view later.

### Status lines

Some extensions have one thing worth seeing all the time, such as Objective's current task. An extension gives SillyTavern a short text with a label, and optionally an icon and something to do on a tap. SillyTavern shows it above its chat input, so every user gains from it, and the app shows the same lines below its header ([#6456](https://github.com/SillyTavern/SillyTavern/pull/6456), open). A tap can lead to everything a button can. Lines appear once SillyTavern has opened the chat.

Wolf chose the place from three rendered alternatives ([D21](DECISIONS.md#d21--status-lines-sit-below-the-header-2026-12-19)). There are no progress bars, badges or priorities until a real extension needs one. Objective's current task is the first ([Extension-Objective#18](https://github.com/SillyTavern/Extension-Objective/pull/18), open).

### Extensions that want to adapt

No extension has needed more than a marker so far, so core has no call that tells an extension which interface it runs in. `body.st-companion` marks the companion view, and `--st-companion-top` and `--st-companion-bottom` give the height of the native header and composer. The app keeps these three names stable.

### What was checked

On 2026-12-18, in Chromium and WebKit on a desktop, with SillyTavern's built-in extensions and the same six:

- Ten rows for the chat, including Nihongo Helper's button beside the input, and five for a message, each with the right label and icon.
- Generate Image's seven choices and Nihongo Helper's four tools come back as submenus, and fold up in the page afterwards.
- The Gallery and Author's Note fill the panel view and close.
- A file picker waits, a drawer is recognised, a button of a chat that is no longer open is refused.
- Not checked anywhere: whether the held-back file picker opens on iOS.
- SillyTavern also marks the containers around wand entries as buttons, so only the innermost entries count. Otherwise "Translate Chat" and "Translate Input" become one dead row.
- WebKit reports outdated styles for elements inside `display: none`, so the page keeps its layer of panels laid out but invisible.

On 2026-12-19, status lines in Chromium and WebKit with the test extension: both lines arrive with their icons, quick changes end with the newest text, a tap opens a window in the panel view or a submenu, and a line that is gone is refused.

On 2026-12-18 as well, with five widely used extensions in their current versions, in Chromium and partly in WebKit (marked):

| Extension | Result |
| --- | --- |
| [Dice](https://github.com/SillyTavern/Extension-Dice) | Works: the dice are a submenu, and the roll lands in the chat (WebKit too) |
| [Prompt Inspector](https://github.com/SillyTavern/Extension-PromptInspector) | Works: its row switches it on, and its editor opens as the page's popup before each request (WebKit too) |
| [Guided Generations](https://github.com/Samueras/GuidedGenerations-Extension) | Works since its button row below the input counts too ([#6434](https://github.com/SillyTavern/SillyTavern/pull/6434)), its menus are submenus and its windows use the panel view. Guided Response, Edit Intros and Corrections were tried; Guided Response, Corrections and the menus in WebKit too |
| [Objective](https://github.com/SillyTavern/Extension-Objective) | Its two rows work, and completed a task. The objective and its tasks are set in full SillyTavern. It logs an error after creating tasks, in any browser, because it calls a function it doesn't have |
| [Top Info Bar](https://github.com/SillyTavern/Extension-TopInfoBar) | Hidden. It offers chat search, chat files and connection profiles, which the app mostly has itself |

## Why this needs no app update

- The app receives descriptions, not code. A new extension is new data for the same menus.
- When SillyTavern changes its layout, its own list changes with it.
- The app ignores fields and kinds it doesn't know, and full SillyTavern always has everything.
- Extension code keeps running in the page, where it runs today.

A new *kind* of native place, such as a widget, still needs an app update.

## Limits

- **No native device access for extensions.** The layer covers menus and page content. Apple's [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), 4.7.2, don't let an app expose native platform APIs to such software without Apple's permission. It also keeps the bridge's rule that an extension gains nothing beyond what the page can already do ([Architecture](ARCHITECTURE.md)).
- **Extensions belong to the user's server.** The app is a client for the SillyTavern the user runs, with whatever they installed there, like apps for other self-hosted servers. It neither offers nor lists extensions itself.
- Labels and icons from extensions are untrusted text: shown, never interpreted.
- **Loading is not working.** That an extension loads without errors says nothing about its functions. Only the results under [What was checked](#what-was-checked) are claims, and only for what was tried.
- **Silent writes to the chat box are missed.** The app's draft follows the page when the text changes through an event, a Quick Reply or full SillyTavern. An extension that sets the text without an event goes unnoticed.
- **An older SillyTavern** that lacks only these parts keeps the conversation, without the native popups and rows. One older than the [minimum](DEVELOPMENT.md#minimum-sillytavern) gets full SillyTavern instead. No automated test covers either yet.

## Order

1. **Popups:** the events are merged with [#6433](https://github.com/SillyTavern/SillyTavern/pull/6433). The app draws the plain ones and brings the others to the front.
2. **Actions in core:** merged with [#6434](https://github.com/SillyTavern/SillyTavern/pull/6434). Moving SillyTavern's built-in extensions over is optional, because the list has their buttons already.
3. **Extension rows in the app's menus,** with submenus and the panel view: built.
4. **Status lines:** the app's side is built, the SillyTavern part is open ([#6456](https://github.com/SillyTavern/SillyTavern/pull/6456)). Objective is the first to use it ([Extension-Objective#18](https://github.com/SillyTavern/Extension-Objective/pull/18), open): its current task, and a tap opens its window.
5. **A page for extension authors:** the [guide](extension-guide.md), with an example that the simulator tests use. It should move to SillyTavern's own documentation once the app is released.
6. **Test widely used extensions** and publish what works. The first five are above.

The app's CI can test against an open core pull request before it is merged ([Development](DEVELOPMENT.md)).
