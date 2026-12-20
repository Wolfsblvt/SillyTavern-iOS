# Experience

## Meaning

This is the accepted screen-by-screen experience of SillyTavern for iOS: what each screen shows, how navigation, gestures and the main conversation controls behave, and how the app adapts across iPhone, Apple's foldable Duo, and iPad. Wolf ratified the rendered whole on 2026-12-17 through the interactive [mockup](mockup/). The visual system is in [DESIGN.md](../DESIGN.md), and the native/web mapping is in [Implementation](implementation.md). Where this text and the mockup disagree, the mockup shows what was seen and ratified; correct this text.

The mockup is a design artifact with synthetic content. It proves no integration with a real SillyTavern instance.

## Principles

- **SillyTavern's functionality is the pillar; its current mobile layout is not a baseline.** The app redesigns the phone experience freely while keeping SillyTavern's capabilities and vocabulary.
- **The user's SillyTavern, recognisably.** Appearance comes from their active SillyTavern theme (see [DESIGN.md](../DESIGN.md)).
- **What the user focuses on, without the bloat.** Text, streaming, writing, swipes, Quick Replies, slash commands, macros and the character's presence come first. Everything else is one tap away in full SillyTavern.
- **The server stays the source of truth.** The app shows and drives the user's instance; it does not keep a second copy of chats, characters or settings.

## Connecting

1. The user enters their server address.
2. The app shows connection progress, and then either the account picker or a clear failure. Failures distinguish an unreachable server from one whose whitelist refused this device, and each states what to do next.
3. Several servers can be saved.

Settings → Server shows the connection state, SillyTavern version and signed-in user, with Reconnect, Sign out and Add a server. Losing the connection shows a reconnecting bar without hiding what is already on screen.

## Chats (home)

- **One row per character or group**, not one per chat file. A row shows the avatar, the name, the last line of the most recent conversation, its time, and a dot when a reply or picture arrived while the chat wasn't on screen. The dot covers all of their chats; the list of chats in the title sheet and the profile shows which one is meant.
- **A favourites strip** of avatars sits above the list. It holds the user's SillyTavern favourites, even ones with no chat yet.
- **Search** covers character names and message text.
- The user's **persona avatar** sits in the corner and opens Settings.
- Long-pressing a row offers Add to or Remove from favourites, New chat, Profile and Delete chat.
- Loading shows avatar-shaped placeholders that follow the active avatar shape.

## Library

The Library is a separate tab for everyone the user has, not just recent conversations. It offers tag filters, groups, and a grid of character cards. A card opens the profile. Characters are created and imported in full SillyTavern. A character card opened with the app, from Files or another app's share sheet, is imported too, and its profile opens.

## Profiles

A character or group profile shows:
- its art
- all of its chats, with branches marked
- alternate greetings
- expression sprites, where the character has them
- **Edit in SillyTavern**, which opens the original editor

A new chat can start from any greeting.

## Conversation

### Header
The header shows the back button, the character's avatar, and the character's name over the chat name.
- Tapping the **name** opens a sheet for this character: search in this chat, every chat with branches, New chat, Rename, and the profile.
- Tapping the **avatar** opens or closes the stage.
- The trailing **sliders** button opens the AI configuration sheet.

### Status lines
Extensions can keep a short text in view, such as the current task. It sits on one line below the header, and below the stage when that is open. Without any, nothing is there.
- One line that fits: a tap does what the extension wants, if anything.
- Several, or a text that is too long: the first shows with the number of others, and a tap unfolds them all, each with its extension's name. The arrow, or using a line, folds them up again, and so does typing.

### Transcript
- Text uses the full width. In 1:1 chats there are no avatars beside messages.
- In groups, avatar and name appear only where the speaker changes. A setting can show them on every message.
- The user's own messages follow the theme's chat style (see DESIGN.md).
- Rich content renders as SillyTavern renders it, including:
  - HTML panels, tables and code
  - `<details>` blocks and images
  - collapsible reasoning
- Long histories load earlier messages on demand.
- Notes and generation errors appear inline. Errors offer Retry.
- Streaming follows the reply as it arrives. Scrolling up pauses following.

### Stage
The character's art or expression sprite lives on a stage, not beside the text.
- **On demand (default on phone):** the stage opens from the header avatar as a band above the chat.
- **Always:** the stage stays visible as a hero that folds away while the user reads back or types.

The open Duo shows the stage beside the chat (see Devices).

### Swipes
Swipes are first-class.
- A docked **swipe bar** above the composer shows previous, the counter and next, plus **New** for a new swipe.
- Dragging the last reply sideways changes swipe. Pulling past the last swipe creates a new one.
- There is **no Regenerate** (a new swipe is better in every case) and **no Continue** (it does not work on the Chat Completion APIs most users run). Wolf's own "continue from here" flows run as Quick Replies.

### Quick Replies
- The existing SillyTavern Quick Reply sets render as native controls.
- One or two **pinned** replies sit on the swipe bar for one-tap use.
- The pinned choice is saved in SillyTavern for the user's account, so it follows them between devices.
- A tray button opens every set, including nested sets as drill-in lists.
- The tray links to pin selection and to the Quick Reply editor in SillyTavern.

### Composer
- Return inserts a newline. Send is the paper-plane button, which becomes **Stop** while generating.
- A key row above the keyboard adds `*…*`, `"…"`, `/` and `{{ }}`.
- Typing `/` or `{{` opens compact autocomplete. It is a rebuilt, phone-sized list instead of SillyTavern's full-screen signature popup.
- The ≡ button opens **Add and open**:
  - attach a file
  - the buttons of SillyTavern's extensions, such as Generate Image, with their own icons; a button with more behind it opens a submenu
  - World Info, Author's Note, Extensions and this chat in the original interface, each opening in full SillyTavern

### Message actions
Long-pressing a message opens a menu: Copy, Edit, Branch from here, Checkpoint, Hide from prompt, More in SillyTavern, and Delete. Below them are the buttons extensions add to messages. On the user's own messages **Edit comes first**, because editing one's own message is the common case. Delete offers undo.

### AI configuration
The sliders sheet holds what people tune mid-chat:
- connection profile
- sampler preset
- reasoning effort (Off, Low, Medium, High)
- temperature
- a link to all AI Response Configuration in SillyTavern

The persona is not among these quick controls. The chat's title sheet shows who the user is in this chat, and why, under **You**. It opens the persona page:

- The persona in use and the reason: locked to this chat, connected to the character or group, the default, or only for now. "Only for now" names who is back the next time the chat opens.
- Three switches, SillyTavern's own locks: **In this chat**, **With** the character or group, and **By default**.
- All personas, with marks for their locks. A tap switches.
- **Manage personas in SillyTavern** for descriptions, pictures, lorebooks and backups.

When several personas are connected and SillyTavern is set to allow that, opening the chat asks **Who are you here?** It offers the connected personas, **Remember for this chat**, and **None**.

### Groups
Group chats add **Who answers next**: Automatic (SillyTavern's group reply order) or a specific member. A link opens group settings in SillyTavern.

### New chat and empty states
A new chat shows the character's greeting and offers its alternate greetings as swipes. A character with no chats starts directly in a new one.

## Navigation and gestures

- The **left screen edge always goes back**, and a back button is always there too. Edge-back can be turned off in Settings.
- Swipes take the horizontal drag on the last reply, not the screen edge.
- **Notifications land on the message.** A notification opens the conversation at the message it announced, and the notification text follows the swipe that is shown.

## Full SillyTavern

Full SillyTavern is the live original page of the same session, shown full screen with a small **Back to the app** button. It is a flip, not a new login or a reload. Rows throughout the app, marked with an outward arrow, deep-link into the matching SillyTavern panel. Examples: theme, avatar style, personas, Quick Reply editor, World Info, AI Response Configuration, group editor and message details.

## Settings

Settings belong to the app. Everything else, from presets to lorebooks, lives in SillyTavern. The sections:

- **Persona:** one row that opens the persona page, here without a chat: switch, set the default, or manage personas in SillyTavern.
- **Appearance:**
  - Look: SillyTavern theme (default) or iOS.
  - In the SillyTavern look, the current Theme and Chat style, each opening SillyTavern.
  - In the iOS look: System, Light or Dark, and own messages as Bubble or Plain.
  - Avatars: SillyTavern's avatar shape.
  - Colour: the theme's colour, or From character, which is a supporter extra.
  - Character stage: On demand or Always.
  - Outer screen, on an iPhone Duo: see [Outer screen](#outer-screen).
  - Avatar and name on every message.
  - Text size follows iOS.
- **Reading:** colour quoted speech; follow the reply while it streams.
- **Gestures:** left edge goes back; drag the last reply to change swipe.
- **Server:** connection, saved servers, sign out, and [Features & compatibility](#features--compatibility).
- **Notifications:** reply finished, generation failed, only when I've left the chat.
- **SillyTavern:** open full SillyTavern, User Settings, Extensions.
- **About:** What's New, Roadmap & requests, Send feedback, Supporter extras.

Checkboxes are SillyTavern's square checkboxes in the SillyTavern look.

### Features & compatibility

It describes the connected server. The first row shows the server, its SillyTavern version and the app version. Without a connection it shows the version and time of the last check. Features follow in groups, what is missing first:
- **Requires SillyTavern x.y.z:** what a newer server adds, with a link to the update guide. Features that need a newer app get the same kind of group, with a link to the App Store.
- **Requires an iPhone Duo**, on other devices.
- **In the app.**
- **In full SillyTavern:** each row opens the matching panel.

### What's New

The app's releases, newest first. A row opens the feature it names when there is a place to open. The app's version is separate from the server's SillyTavern version.

### Roadmap & requests

- The list comes from the app's GitHub issues, grouped as In development, Planned, Considering and Released. It can be searched and read without a GitHub account.
- An issue shows its status, title and text. Voting and commenting open GitHub.
- The time of the last update is always shown. Without GitHub, the last known list stays.

### Send feedback

1. Bug, Idea or Other, with a title and one or two fields. Matching issues appear while the title is typed.
2. Include diagnostics is off. Switched on, it lists every entry with its value, and each can be left out: app version, device and iOS version, SillyTavern version, screen, last error category. Chats, characters, addresses and logs are never part of it.
3. Send as a public GitHub issue or as a private message. Other starts as private.
4. Preview shows the exact text and where it goes. A GitHub issue continues on GitHub, filled in.

## Supporter extras

One permanent purchase unlocks extra app icons, the colour from the character, and an own colour for single characters ([D22](../DECISIONS.md)). The sheet shows a small preview that follows the chosen icon and character, before and after the purchase. The button with the App Store's price stays in view; Restore Purchases is a row of its own. Supporters see a thank-you, and a filled heart in Settings that can be switched off. Every function, theme, look, server, update and notification stays free.

## Outer screen

On an open iPhone Duo, the outer screen can show the character to the outside ([D24](../DECISIONS.md)). It is off at first. Switching it on asks for the camera, because iOS shows content there only while the camera runs.

- **Picture:** the character with their expression in front of the scene, or the full card without expressions.
- **Book cover:** a cloth cover in the character's colour, with the picture in an arched window and the name below.
- A new expression fades in. In a group it shows who spoke last. Messages never appear there.
- It is on while a chat fills the open screen, and dark in full SillyTavern, in other apps and when the phone is closed.
- The camera preview iOS asks for is a small round view in the chat header. It opens the setting, which shows it larger.
- Without camera access, the switch is unavailable and a row leads to iOS Settings.

## Devices

- **iPhone and Duo outer:** a single navigation stack with Chats and Library tabs. The Duo outer screen is for a quick notification and fast access to a chat.
- **Duo inner, landscape:** a book split at the fold, with the character stage beside the chat. Toggles swap the stage for the chat list, or hide it for full-width chat.
- **Duo inner, portrait:** the stage is a band above the chat.
- **iPad:** list, conversation and a character column.
- **iPad Split View:** the layout follows the available width.
- **Light and dark** follow the theme in the SillyTavern look, and the system in the iOS look.
- **Text size** follows Dynamic Type, including accessibility sizes.

Duo support is secondary to iPhone, but the layouts are designed for it.

## Not designed here

These are recorded for their own planning, not missing from this design:

- **World Info on mobile.** Wolf calls it the heart of SillyTavern; it needs its own planning session. Until then it opens in full SillyTavern.
- **Apple Intelligence** for expression classification and character colour extraction is an idea to explore. It touches what runs natively, so it needs its own decision.
- **Parallel chat histories** are not worth considering now.
