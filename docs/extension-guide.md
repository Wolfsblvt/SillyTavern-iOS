# Guide for extension authors

## Meaning

This guide is for authors of SillyTavern extensions who want theirs to work well in the iOS app. It says what works without changes, which of SillyTavern's calls put a feature into the app's own menus, and how to test on a computer. It comes with a complete example, [Story Journal](../examples/story-journal/index.js). What the app does behind this, and which extensions were tested, is in [Extension support](extension-support.md). How to write an extension at all is in [SillyTavern's documentation](https://docs.sillytavern.app/for-contributors/writing-extensions/).

The app is in development, and so are some of the calls. [Versions](#versions) says which SillyTavern has them.

## In short

- **There is nothing to port.** The app runs your extension in the real SillyTavern page. There is no separate iOS version and no app-only API.
- **Macros, slash commands, events, prompt interceptors, function tools and changes to messages** need no work.
- **Buttons:** register them with `actions`. The app shows them in its menus.
- **Questions:** use SillyTavern's `Popup`. The app draws plain ones itself.
- **A short text to keep in view:** use `statusLines`.
- **Settings** stay where they are. The user reaches them in full SillyTavern, which is always one tap away.

All of this improves the extension in a browser too.

## Where things show up

The app draws its own header, menus and message box. The chat between them is SillyTavern's page.

| Your extension adds | With | In the app |
| --- | --- | --- |
| A button for the chat | `actions.register`, place `wand` | A row in **Attachments and tools**, behind the ≡ button |
| A button beside the message box | `actions.register`, place `input` | A row in the same menu |
| A button on every message | `actions.register`, place `message` | A row in the menu of a long-pressed message |
| A question, or a choice of buttons | `Popup` | A dialog of the app, or your popup over the chat |
| A short text to keep in view | `statusLines.set` | A line below the header |
| A movable panel | SillyTavern's layer for them, `#movingDivs` | Fills the screen below a title bar with **Done** |
| Something inside a message | Your own elements | Exactly that |
| Settings | `#extensions_settings` | In full SillyTavern |
| A bar above the chat | Your own elements | Hidden. Use a status line or an action |

Buttons you put into the wand menu, the message buttons or the message box by hand are found as well. An action is still the better choice, because it keeps working when SillyTavern changes its layout.

## Buttons

```js
const { actions } = SillyTavern.getContext();

actions?.register('my-extension:summarize', {
    place: 'message', // or 'wand', 'input'
    label: 'Summarize',
    icon: 'fa-list',
    run: ({ messageId }) => summarize(messageId),
});
```

- Start the ID with the name of your extension. Each ID can be registered once.
- The label is all the user sees in a menu, so name what the button does.
- The icon is the name of a solid Font Awesome icon, as elsewhere in SillyTavern.
- `register` returns a handle with `unregister()`.

A tap can do its work right away, or open a popup, a menu, a panel, a file picker or one of SillyTavern's drawers. The app follows along. If you have to load something first, open the popup or panel at once and fill it when the data is there. A menu or window that comes within three seconds still shows, but the user is back in the chat by then and sees it pop up.

## Popups

```js
const { Popup } = SillyTavern.getContext();

const name = await Popup.show.input('New tracker', 'What is it called?');
const sure = await Popup.show.confirm('Delete tracker?', 'Its history is lost.');
```

The app turns a popup into a dialog of its own when the content is **plain**: text with simple formatting, lists, labelled checkboxes, and what the popup itself declares, such as its input, `customInputs`, `customButtons` and button texts.

Anything else stays your own popup, shown over the chat. That includes links, images, tables, buttons, dropdowns and everything with a click handler. Nothing is lost, but it has to work on a phone:

- Let the content scroll with `allowVerticalScrolling: true`.
- Avoid fixed widths. An iPhone is about 400 points wide.
- Make everything to tap at least 44 points high and wide.
- Don't hide anything behind hovering, such as an explanation in a tooltip.
- Give a button that is only an icon an `aria-label`. VoiceOver reads the icon's character otherwise, even if there is a `title`.

The caller gets the same result in both cases.

## Status lines

```js
const { statusLines } = SillyTavern.getContext();

statusLines?.set('my-extension:task', {
    label: 'My Extension',
    text: 'Find the lighthouse keeper',
    icon: 'fa-list-check',
    run: openTasks, // optional: what a tap does
});

statusLines?.remove('my-extension:task');
```

One line per extension is usually right. Call `set` again with the same ID to change it, and `remove` it when there is nothing to say. Set it on `CHAT_CHANGED` if it belongs to the chat.

## Windows and panels

A window you add straight to the page, with a `fixed` or `absolute` position, fills the screen in the app if a button opened it. **Done** then clicks the first element in it whose class contains `close`, so give your close button such a class. If there is none, the app hides the window.

Use a popup if you can. It works everywhere, and the app knows what it is.

## The message box

The app has its own message box and keeps it in step with `#send_textarea`. Read its value as usual. After changing it, say so, or the app doesn't notice:

```js
const input = document.getElementById('send_textarea');
input.value = text;
input.dispatchEvent(new Event('input', { bubbles: true }));
```

## Styles for the app

Try to do without them. If something in the page needs room, these three names are stable:

| Name | Meaning |
| --- | --- |
| `body.st-companion` | The page shows the chat inside the app. It is not set in full SillyTavern |
| `--st-companion-top` | Height of the app's header, as a CSS length |
| `--st-companion-bottom` | Height of the app's message box and what is above it |

```css
body.st-companion .my-floating-badge {
    top: calc(var(--st-companion-top) + 8px);
}
```

Don't use the class to switch features off. Full SillyTavern runs in the same page, and the user can change between the two at any time.

## The app in the background

iOS stops the page soon after the user leaves the app, and may end it. Timers stop with it, and the page can start anew later.

- Save when something changes, not on a timer or when the page closes.
- Keep what belongs to a chat in `chatMetadata`, and read it from a fresh `getContext()`.
- After waiting for the user or the server, check that the same chat is still open.

## The example

[Story Journal](../examples/story-journal/) keeps short notes with a chat. It registers a button for the chat and one for messages, asks for the note in a popup the app draws, lists the notes in one the page draws, and keeps the latest in a status line. It has fewer than 80 lines, and none of them is for the app.

To try it, copy the folder to `data/<your user>/extensions/` in SillyTavern and reload.

## Testing without an iPhone

1. Open SillyTavern in a browser at a width of 400 pixels, in Safari if you can, since the app uses the same engine.
2. Use your extension as if by touch: no hovering, no right-click, no keyboard shortcuts.
3. Check what the app will list, in the browser's console:

   ```js
   const { actions, statusLines } = SillyTavern.getContext();
   console.table(actions.list('wand').map(({ id, label, icon }) => ({ id, label, icon })));
   console.table(actions.list('message', { messageId: 0 }).map(({ id, label, icon }) => ({ id, label, icon })));
   console.table(statusLines.list());
   ```

   A button without a label is not shown in the app.

If something works there and not in the app, [open an issue](https://github.com/Wolfsblvt/SillyTavern-iOS/issues) with the name of the extension and the steps.

## Versions

| Call | SillyTavern |
| --- | --- |
| `Popup` | Every version the app supports |
| `actions` | 1.20.0 ([#6434](https://github.com/SillyTavern/SillyTavern/pull/6434), merged into `staging`) |
| `statusLines` | Not merged yet ([#6456](https://github.com/SillyTavern/SillyTavern/pull/6456)) |

The `?.` in the examples skips a call where SillyTavern doesn't have it. If your extension supports older versions, keep adding its button by hand there.

## What the app doesn't offer

- **No access to the device**, such as notifications, widgets or contacts. [Extension support](extension-support.md#limits) says why.
- **No list of extensions.** Users install yours in SillyTavern, as always.
