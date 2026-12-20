# Outside the app

## Meaning

This folder holds the design work for how SillyTavern shows up outside the app: on the Home Screen, the Lock Screen and StandBy, in the Dynamic Island, and through Siri, Shortcuts, Search and the share sheet. It is a **draft that Wolf has not ratified**. Nothing here is accepted design or built behaviour, and the [ratified design](../README.md) does not include it yet. All characters and chats are the mockup's synthetic ones.

## What is here

- [Research](research.md): what iOS offers, what comparable apps do, and what the app's architecture allows.
- The prototype (`index.html`, `outside.js`, `outside.css`): one device that switches between the places, with the phone locked or unlocked, the widget's options, the state of a reply and SillyTavern's themes.
- The overview (`overview.html`): chosen states of the prototype side by side at real size.

The prototype reads the character art and the sample chats from the [mockup](../mockup) and the fonts from the app, and changes neither.

## Open it

```sh
node docs/design/outside-the-app/serve.mjs
```

Then open http://127.0.0.1:8141/docs/design/outside-the-app/overview.html for the overview, or http://127.0.0.1:8141/ for the prototype. The address keeps the chosen state, so a link shows one exact screen.

## What it shows

- **The character widget.** It shows the character of the last chat with the expression their last reply left them with. Only the story changes it. Three directions are drawn: A · Portrait (the picture in its place), B · Standing (the cut-out sprite on SillyTavern's panel) and C · Last line (a piece of the chat).
- **Its options.** `Character`, `Name`, `Last message` and `When locked` with `Hidden`, `Outline` and `Shown`. Without options the widget shows the picture and nothing else; while the phone is locked it shows nothing of the character.
- **Lock Screen and StandBy.** The same widget in the forms iOS gives it there: one colour on the Lock Screen, without its background in StandBy, red at night.
- **Reply in progress.** A Live Activity on the Lock Screen and in the Dynamic Island from the moment a message is sent until the reply is ready, has failed, or no news arrived.
- **Opening a chat.** `Open Chat` and `Open Last Chat` in Shortcuts and Siri, characters in Search, and a control for Control Center, the Lock Screen and the Action button.
- **Share sheet.** Characters as share targets, off by default.

## Assumptions in the drawings

- iOS draws the Lock Screen, StandBy, the Dynamic Island, the widget settings, Shortcuts, Search, Control Center and the share sheet itself. They are redrawn here by hand to show the app's parts in their surroundings.
- Apple has not documented StandBy on the folded iPhone Duo or the exact place of its upright Dynamic Island. Both are drawn as assumptions.
- The app has no approved icon yet. The speech bubble is the mockup's placeholder.
