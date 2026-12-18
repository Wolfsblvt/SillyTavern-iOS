# Extension support

## Meaning

This document says how SillyTavern extensions fare in the app today, and how the app will support them without an app update for each one. Wolf set the direction on 2026-12-18. The design below is a proposal, and nothing in it beyond "Today" is built. It isn't needed for the first alpha, but new work on the bridge and the native menus should fit it.

Wolf: "SillyTavern thrives on the ecosystem of extensions. That means people use tons of them. Some will work out of the gate with the app. Some might not. We should build an API/connector layer for extensions to work with the iOS app, without us having to update the iOS app itself."

## Today

The app runs the real SillyTavern page, so extensions load and run as they do in a browser. Native parts replace some of SillyTavern's controls, and whatever an extension adds to a replaced control is hidden. Checked on 2026-12-18 in the companion view (WebKit on a desktop, not a device) with a pretend extension, SillyTavern's built-in extensions and six of Wolf's: Dialogue Colors, Greeting Tools, Nicknames, Nihongo Helper, Pronouns and Silly Sim Tracker. All six load without page errors.

| What an extension adds | In the conversation view |
| --- | --- |
| Macros, slash commands | Work, and appear in the native composer's suggestions |
| Changes to messages: rendering, buttons and panels inside them | Work, because the transcript is SillyTavern's own |
| Popups and short messages | Appear between the native header and the composer |
| Elements floating over the page | Appear, but can end up under native controls |
| Prompt interceptors, function tools, events | Not affected by the view, not tested separately |
| Entries in the wand menu | **Hidden.** SillyTavern's own extensions are affected too: Generate Image, Caption, Gallery, TTS, Translate, Token Counter, Data Bank |
| Buttons on a message (the "…" menu) | **Hidden.** The native message menu has a fixed list |
| Buttons beside the input, a bar above the chat, top bar drawers, movable panels | **Hidden.** A panel such as the Gallery opens unseen |
| Settings | In full SillyTavern |

Full SillyTavern always has everything. One gap isn't about hidden controls: a popup that opens while the user is in the chat list waits where nobody sees it.

## Popups come first

SillyTavern core and its extensions ask almost everything through popups, and all of them go through one `Popup` class with a type, buttons, declared inputs and one result. Wolf, who reworked that engine, suggested on 2026-12-18 building them natively on it.

- **Native:** a confirm, input or text popup whose content is plain text becomes an app sheet with its title, text, buttons, input field and declared extra inputs. In core, confirm and input make up roughly seven of ten popup calls, though not all of those have plain content.
- **The page's own popup:** anything with live content, such as a form, a list to click, an image or the crop tool. The app doesn't rebuild it. It stays between the native header and composer, as today.
- **When in doubt, the page's own popup.** An extension may fill or change a popup after it opens, so content that changes falls back too.

Either kind comes to the front wherever the user is, including the chat list.

Checked on 2026-12-18 against SillyTavern's engine in WebKit: a script outside the popup can read its title, text, buttons and declared inputs, fill the fields and answer it. The caller gets the same result as from a tap, and a popup that refuses to close stays open. The app side isn't built.

Core needs one small addition: an event when a popup opens, changes and closes. Today there is none. The older `callPopup` has its own dialog and stays on the page.

## The layer

**SillyTavern describes its actions, and the app draws what it is told.** The knowledge of where extensions put their buttons lives in SillyTavern core, next to the menus themselves. It must not live in the app: a list of page elements there would break with every layout change and need an app update, which is what this layer is meant to avoid.

### One list of actions

A new group on the context, in the style of `chatInput` and `swipe`:

```js
// Sketch, not an existing API
const { actions } = SillyTavern.getContext();

// Extensions: declare once, and SillyTavern and the app both show it
actions.register({
    id: 'my-extension.summarize',
    label: 'Summarize',
    icon: 'fa-list',
    place: 'message', // or 'chat', 'input'
    isAvailable: ({ messageId }) => canSummarize(messageId),
    run: ({ messageId }) => summarize(messageId),
});

// Interfaces such as the app: read and run
actions.list({ place: 'message', messageId }); // [{ id, label, icon, group }]
await actions.run(id, { messageId });          // what opened: nothing, more actions, or a panel
```

`list` also returns what extensions added the old way, by editing the page: entries in the wand menu, buttons on a message, buttons beside the input. **So existing extensions work unchanged**, and authors gain from moving over because their action then survives layout changes. An event says when the list changed.

### What a tap leads to

Many entries don't finish with the tap. These are the cases found in real extensions:

| What opens | Example | In the app |
| --- | --- | --- |
| Nothing visible, or a short message | Copy, Exclude from prompts | The menu closes |
| A popup | Data Bank, Token Counter, swipe history | The popup rules above |
| More entries | Generate Image's seven choices, Nihongo Helper's four tools | A native submenu |
| A movable panel | Gallery | The panel view |

### The panel view

A panel stays in the page, because its content is alive there and can't move to another view. The app takes its composer away, gives the panel the whole area below a native title bar with **Done**, and returns to the chat afterwards. The same view serves drawers, settings blocks and a bar above the chat.

### Extensions that want to adapt

An extension can ask which interface it runs in and which places that interface shows. Until core offers that, `body.st-companion` marks the companion view, and `--st-companion-top` and `--st-companion-bottom` give the height of the native header and composer. The app keeps these three names stable.

### What was tried

A prototype in the page read and clicked the hidden originals. It isn't in the app.

- Ten wand entries and nine message buttons were read with the right label and icon. Nihongo Helper's button beside the input was found too.
- Clicking a hidden original works: Data Bank, Token Counter, Gallery, Generate Image, checkpoint, copy and swipe history all responded.
- SillyTavern also marks the containers around wand entries as buttons, so only the innermost entries count. Otherwise "Translate Chat" and "Translate Input" become one dead row.
- Submenus, floating lists and panels can be told apart by what becomes visible after the tap.
- The Gallery filled the area below the header in the panel view, and its own close button still worked.

## Why this needs no app update

- The app receives descriptions, not code. A new extension is new data for the same menus.
- When SillyTavern changes its layout, its own list changes with it.
- The app ignores fields it doesn't know. A place it doesn't know opens in the panel view, and after that there is full SillyTavern.
- Extension code keeps running in the page, where it runs today.

A new *kind* of native place, such as a widget, still needs an app update.

## Limits

- **No native device access for extensions.** The layer covers menus and page content. Apple's [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), 4.7.2, don't let an app expose native platform APIs to such software without Apple's permission. It also keeps the bridge's rule that an extension gains nothing beyond what the page can already do ([Architecture](ARCHITECTURE.md)).
- **App Store review is open.** Guideline 4.7 also sets duties for plug-ins an app offers, such as an index of them. Whether those apply when the extensions come from the user's own server needs an answer before a store release.
- Labels and icons from extensions are untrusted text: shown, never interpreted.

## Order

1. **Popup event in core, native popups in the app.** Popups are what people meet most.
2. **Actions in core,** including the old-style entries, with SillyTavern's built-in extensions as its first users.
3. **Extension rows in the app's menus,** with submenus and the panel view.
4. **The interface question in core,** and a page for extension authors.
5. **Test widely used extensions** and publish what works. From their source, Top Info Bar, Objective, Dice, Prompt Inspector and Guided Generations use the places above; they have not been run.

1 and 2 are separate SillyTavern pull requests, after 1.20.0.

Until then, native menus should take their rows from lists, so that extension rows can join them.
