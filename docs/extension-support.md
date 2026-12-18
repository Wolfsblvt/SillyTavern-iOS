# Extension support

## Meaning

This document says how SillyTavern extensions fare in the app today, and how the app will support them without an app update for each one. Wolf set the direction on 2026-12-18. The design below is a proposal, and nothing in it beyond "Today" is built. It isn't needed for the first alpha, but new work on the bridge and the native menus should fit it.

Wolf: "SillyTavern thrives on the ecosystem of extensions. That means people use tons of them. Some will work out of the gate with the app. Some might not. We should build an API/connector layer for extensions to work with the iOS app, without us having to update the iOS app itself."

## Today

The app runs the real SillyTavern page, so extensions load and run as they do in a browser. Native parts replace some of SillyTavern's controls, and whatever an extension adds to a replaced control is hidden. Checked on 2026-12-18 with a pretend extension in the companion view (WebKit on a desktop, not a device):

| What an extension adds | In the conversation view |
| --- | --- |
| Macros, slash commands | Work, and appear in the native composer's suggestions |
| Changes to messages: rendering, buttons and panels inside them | Work, because the transcript is SillyTavern's own |
| Popups | Appear. A tall one may reach under the native header and composer (not tested) |
| Elements floating over the page | Appear, but can end up under native controls |
| Prompt interceptors, function tools, events | Not affected by the view, not tested separately |
| Entries in the wand menu | **Hidden.** SillyTavern's own extensions are affected too: Generate Image, Caption, Gallery, TTS, Translate, Token Counter, Data Bank |
| Buttons on a message (the "…" menu) | **Hidden.** The native message menu has a fixed list |
| Buttons beside the input, top bar drawers, movable panels | **Hidden** |
| Settings | In full SillyTavern |

Full SillyTavern always has everything. One gap isn't about hidden controls: a popup that opens while the user is in the chat list waits where nobody sees it.

## Popups come first

SillyTavern core and its extensions ask almost everything through popups, and all of them go through one `Popup` class with a type, buttons, declared inputs and one result. Wolf, who reworked that engine, suggested on 2026-12-18 building them natively on it.

- **Native:** a confirm, input or text popup whose content is plain text becomes an app sheet with its title, text, buttons, input field and declared extra inputs. In core, confirm and input make up roughly seven of ten popup calls, though not all of those have plain content.
- **The page's own popup in an app sheet:** anything with live content, such as a form, a list to click, an image or the crop tool. The app doesn't rebuild it.
- **When in doubt, the page's own popup.** An extension may fill or change a popup after it opens, so content that changes falls back too.

Either kind comes to the front wherever the user is, including the chat list.

Checked on 2026-12-18 against SillyTavern's engine in WebKit: a script outside the popup can read its title, text, buttons and declared inputs, fill the fields and answer it. The caller gets the same result as from a tap, and a popup that refuses to close stays open. The app side isn't built.

Core needs one small addition: an event when a popup opens, changes and closes. Today there is none. The older `callPopup` has its own dialog and stays on the page.

## The layer

Three parts. The first needs nothing from extension authors, the second is the proper way, and the third catches the rest.

1. **Mirror what exists.** The adapter reads the entries of the wand menu and of a message's button row: label, icon, state. The app shows them as rows in **Add and open** and in the message menu, and a tap clicks the original. Extensions that use these two places work unchanged.
2. **Declare actions in SillyTavern core.** Extensions add buttons by editing the page, which ties them to one layout. A core API would let them describe an action once. SillyTavern draws it in its own menus, and the app draws it natively:

   ```js
   // Sketch, not an existing API
   SillyTavern.getContext().actions.register({
       id: 'my-extension.summarize',
       label: 'Summarize',
       icon: 'fa-list',
       place: 'message', // or 'chat', 'input'
       isAvailable: ({ message }) => !message.is_system,
       run: ({ messageId }) => summarize(messageId),
   });
   ```

   This is useful without the app as well: extensions stop breaking when SillyTavern's layout changes, and other interfaces can show their actions.
3. **Show an extension's own page content.** For anything that isn't a button, the app shows that part of the page in a sheet: a panel, a drawer, a settings block. Popups with live content already use it.

An extension can also ask which interface it runs in and which places that interface shows, so it can adapt by itself.

## Why this needs no app update

- The app receives descriptions (label, icon, place, state), not code. A new extension is new data for the same menus.
- The adapter ignores fields it doesn't know. A place the app doesn't know falls back to the sheet with the page's own content, and after that to full SillyTavern.
- Extension code keeps running in the page, where it runs today.

A new *kind* of native place, such as a widget, still needs an app update.

## Limits

- **No native device access for extensions.** The layer covers menus and page content. Apple's [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), 4.7.2, don't let an app expose native platform APIs to such software without Apple's permission. It also keeps the bridge's rule that an extension gains nothing beyond what the page can already do ([Architecture](ARCHITECTURE.md)).
- **App Store review is open.** Guideline 4.7 also sets duties for plug-ins an app offers, such as an index of them. Whether those apply when the extensions come from the user's own server needs an answer before a store release.
- Labels and icons from extensions are untrusted text: shown, never interpreted.

## Order

1. Show popups natively, with the popup event as a SillyTavern pull request.
2. Mirror the wand menu and the message buttons. This covers existing extensions without changes to them.
3. Propose the actions API to SillyTavern as its own pull request, with SillyTavern's built-in extensions as the first users.
4. Extend the sheet for page content to panels and drawers, and add the interface query.
5. Test against a set of widely used extensions and publish what works.

Until then, native menus should take their rows from lists, so that extension rows can join them.
