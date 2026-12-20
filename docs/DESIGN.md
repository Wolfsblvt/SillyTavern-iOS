---
name: SillyTavern for iOS
description: A native iPhone and iPad companion that looks like the user's own SillyTavern.
colors:
  st-body: "rgb(220, 220, 210)"
  st-em: "rgb(145, 145, 145)"
  st-underline: "rgb(188, 231, 207)"
  st-quote: "rgb(225, 138, 36)"
  st-blur-tint: "rgb(23, 23, 23)"
  st-chat-tint: "rgb(23, 23, 23)"
  st-user-message: "rgba(30, 30, 30, 0.9)"
  st-bot-message: "rgba(30, 30, 30, 0.9)"
  st-border: "rgb(0, 0, 0)"
  st-shadow: "rgb(0, 0, 0)"
  favourite-gold: "rgb(248, 211, 0)"
  ios-tint-dark: "#ff6a5a"
  ios-tint-light: "#b4281f"
  ios-quote-dark: "#efbd7a"
  ios-quote-light: "#8f5600"
  ios-bg-dark: "#000000"
  ios-bg2-dark: "#1c1c1e"
  ios-bg3-dark: "#2c2c2e"
  ios-bg-light: "#ffffff"
  ios-bg2-light: "#f2f2f7"
  danger-dark: "#ff5a4f"
  danger-light: "#c4271b"
typography:
  st-title:
    fontFamily: "Noto Sans, sans-serif"
    fontSize: "22px"
    fontWeight: 600
  st-section:
    fontFamily: "Noto Sans, sans-serif"
    fontSize: "17px"
    fontWeight: 600
  st-message:
    fontFamily: "Noto Sans, sans-serif"
    fontSize: "16px"
    fontWeight: 400
    lineHeight: 1.5
  st-speaker:
    fontFamily: "Noto Sans, sans-serif"
    fontSize: "15px"
    fontWeight: 600
  st-meta:
    fontFamily: "Noto Sans, sans-serif"
    fontSize: "12px"
    fontWeight: 400
  ios-large-title:
    fontFamily: "SF Pro Display, system-ui, sans-serif"
    fontSize: "34px"
    fontWeight: 700
  ios-body:
    fontFamily: "SF Pro Text, system-ui, sans-serif"
    fontSize: "17px"
    fontWeight: 400
    lineHeight: 1.3
  command:
    fontFamily: "SF Mono, ui-monospace, monospace"
    fontSize: "15px"
    fontWeight: 600
rounded:
  checkbox: "4px"
  field: "6px"
  button: "8px"
  panel: "10px"
  sheet: "16px"
  ios-pill: "22px"
spacing:
  gutter-phone: "20px"
  gutter-wide: "28px"
  gutter-tall: "32px"
  list-pane: "320px"
  stage-phone: "240px"
  stage-duo-outer: "190px"
  stage-tall: "300px"
  transcript-measure: "680px"
  touch-target: "44px"
components:
  panel:
    backgroundColor: "{colors.st-blur-tint}"
    rounded: "{rounded.panel}"
  swipe-bar:
    backgroundColor: "{colors.st-blur-tint}"
    textColor: "{colors.st-body}"
    rounded: "{rounded.panel}"
    height: "44px"
  swipe-bar-new:
    textColor: "{colors.st-quote}"
  quick-reply:
    backgroundColor: "{colors.st-blur-tint}"
    textColor: "{colors.st-body}"
    rounded: "{rounded.panel}"
    height: "44px"
  composer-field:
    backgroundColor: "{colors.st-blur-tint}"
    textColor: "{colors.st-body}"
    rounded: "{rounded.panel}"
    height: "44px"
  message-user-flat:
    backgroundColor: "{colors.st-user-message}"
    textColor: "{colors.st-body}"
    rounded: "{rounded.panel}"
    padding: "10px 13px"
  message-bubble-bot:
    backgroundColor: "{colors.st-bot-message}"
    textColor: "{colors.st-body}"
    rounded: "{rounded.panel}"
    padding: "10px"
  message-bubble-user:
    backgroundColor: "{colors.st-user-message}"
    textColor: "{colors.st-body}"
    rounded: "{rounded.panel}"
    padding: "10px"
  checkbox-checked:
    backgroundColor: "{colors.st-body}"
    rounded: "{rounded.checkbox}"
    size: "22px"
  button-primary:
    backgroundColor: "{colors.st-quote}"
    rounded: "{rounded.button}"
    height: "50px"
  sheet:
    backgroundColor: "{colors.st-blur-tint}"
    textColor: "{colors.st-body}"
    rounded: "{rounded.sheet}"
---

# Design System: SillyTavern for iOS

## Meaning

This is the accepted visual system of the native SillyTavern companion. Wolf ratified the rendered whole on 2026-12-17. Its executable reference is the [design mockup](design/mockup/), and [Design](design/README.md) explains how to open it. It owns colour, type, shape, depth and component styling. Screen behaviour lives in [Experience](design/experience.md), and the mapping to native and web code lives in [Implementation](design/implementation.md).

The colour tokens prefixed `st-` hold the values of SillyTavern's bundled **Dark Lite** theme, which a new install uses. They are role names, not fixed colours. At runtime each one takes its value from the user's active SillyTavern theme on their server. The `ios-` tokens belong to the optional iOS look. No implementation exists yet; tokens describe the ratified mockup, and real code may refine values without changing roles.

## Overview

**Creative North Star: "Your SillyTavern, in your hand"**

The app is a calm phone-sized room built from the user's own SillyTavern. It takes its colours, panel tint, borders, text shadow, chat background, chat style and avatar shape from the theme the user already chose. A SillyTavern user should recognise their instance at a glance, while navigation, gestures, sheets and the keyboard behave as on iOS. It is not a generic SwiftUI app, and it does not copy SillyTavern's desktop layout or its current mobile web layout.

Text is the product. Messages use the whole width at a comfortable measure. In 1:1 chats, avatars never sit beside the text: the character lives in the header and on an optional stage. Controls collect in one docked band above the composer, so the transcript stays clean while swipes and Quick Replies stay under the thumb.

A plain **iOS look**, using system colours and SF type, remains a Settings choice for people who prefer it. It changes only the appearance; every feature works the same in both looks.

**Key Characteristics:**
- The theme comes from the server: colours, panel tint, borders, shadows and background are the user's own SillyTavern theme.
- Reading comes first: full-width text, no 1:1 message avatars, and the character in the header.
- Avatars take SillyTavern's own shape setting: Circle by default, or Square, Rounded or Rectangle.
- Panels are blurred tint with a 1px border, as SillyTavern draws them, laid out the iOS way.
- SillyTavern's own small marks stay: square checkboxes, the ≡ menu, the paper-plane send button and gold favourite stars.

## Colors

The palette is borrowed, not owned: every functional colour is a SillyTavern theme slot. The values in the frontmatter are Dark Lite's.

### Primary
- **Quote Colour** (`st-quote`): the app's accent. It marks quoted speech in messages and also tints links, the New swipe action, unread dots, active controls, autocomplete commands and the primary button. Because it changes with the theme, the accent is always the one the user already sees in SillyTavern.

### Secondary
- **Underline Colour** (`st-underline`): underlined text in messages, as SillyTavern renders it.
- **Favourite Gold** (`favourite-gold`): favourite stars and supporter badges only. It is SillyTavern's own favourite colour and does not change with the theme.

### Neutral
- **Main Text** (`st-body`): all text and icons. Secondary and tertiary text are this colour at 72% and 52% opacity, separators at 13%, and fills at 12%.
- **Italics Text** (`st-em`): italic narration in messages and the left rule of the user's own messages in Document style.
- **Blur Tint** (`st-blur-tint`): every bar, panel, sheet, menu, toast, swipe bar and composer. Drawn with the theme's blur strength behind it.
- **Chat Tint** (`st-chat-tint`): laid over the chat background image. A transparent tint (Azure) lets the background show; an opaque one (Dark Lite) hides it.
- **User and AI Message Tints** (`st-user-message`, `st-bot-message`): message boxes, following the chat style rules below.
- **Border Colour** (`st-border`): the 1px line around panels and boxes.
- **Shadow Colour** (`st-shadow`): text shadow at the theme's shadow width, often zero.

### iOS look
- **iOS Tint** (`ios-tint-dark`, `ios-tint-light`): the iOS look's own warm coral accent. Light mode uses the deeper red for contrast.
- **iOS Quote** (`ios-quote-dark`, `ios-quote-light`): quoted speech in the iOS look.
- **System Backgrounds** (`ios-bg*`): iOS grouped background levels.
- **Danger** (`danger-dark`, `danger-light`): destructive actions and generation errors in both looks.

### Named Rules
**The Borrowed Palette Rule.** Never introduce an app-owned colour where a SillyTavern theme slot fits. If the user changes their theme in SillyTavern, the whole app changes with it.

## Typography

**Body Font:** Noto Sans, SillyTavern's own font, bundled with the app (SIL Open Font License).
**Label/Mono Font:** SF Mono for slash commands and macros in autocomplete.
**iOS look:** SF Pro Text and Display.

**Character:** Quiet and bookish. Noto Sans keeps the app recognisably SillyTavern. Headings are small and medium weight, because iOS large titles read as a generic system app.

### Hierarchy
- **Title** (600, 22px): screen titles such as Chats, Library and a profile name.
- **Section** (600, 17px): section headings, sheet titles and row titles.
- **Message** (400, 16px, line height 1.5): all transcript text, within a 680px measure.
- **Speaker** (600, 15px): speaker names where shown (groups, and Document style off).
- **Note** (400, 14px): status lines.
- **Meta** (400, 12px): timestamps, message numbers, generation time and the chat name under the header title.

All sizes follow the iOS Dynamic Type setting, including the accessibility sizes. The mockup samples Default, Large and Accessibility.

### Named Rules
**The Small Title Rule.** In the SillyTavern look, no iOS large titles. Titles are 22px, weight 600.

## Layout

- **Phone (iPhone, Duo outer):** a single column navigation stack. The Chats and Library tabs sit at the bottom. The conversation transcript uses a 20px gutter and the full width.
- **Wide (Duo inner landscape, iPad, large iPhones in landscape):** a 320px list pane beside the conversation. The list can hide for a wider chat. Duo inner landscape opens as a book split at the fold, with the character stage on one side and chat on the other; toggles swap the stage for the chat list or hide it for full-width chat.
- **Tall (Duo inner portrait):** the stage is a 300px band above the chat with a 32px gutter.
- **iPad:** list, conversation and a character column, and buttons that hide either. Upright, an iPad has room for two, so the same toggles as on the open Duo put the character in the list's place. Split View falls back to the phone or wide layout by width.
- **Stage:** on the phone, the stage opens as a 240px band from the header avatar, or stays on as a hero that folds away while reading back or typing. On Duo outer it is 190px.
- **Bottom band:** the swipe bar, pinned Quick Replies and the Quick Reply tray live in one row directly above the composer.
- **Touch:** every control is at least 44pt.

## Elevation & Depth

Depth comes from SillyTavern's blurred tint panels with a 1px border line, not from shadows. Bars, the composer, the swipe bar, sheets, menus and toasts are tint panels with the theme's blur strength behind them, over the chat background. In the SillyTavern look the only shadow is the theme's text shadow. The iOS look uses system materials and soft menu shadows.

### Named Rules
**The Panel Line Rule.** A floating surface in the SillyTavern look is always tint plus border. If the theme's border is transparent, the surface shows no line, exactly as in SillyTavern.

## Shapes

- **Avatars** follow SillyTavern's avatar style setting:
  - **Circle:** the default.
  - **Square:** 4% radius, from SillyTavern's 2px on a 50px avatar.
  - **Rounded:** 20% radius, from its 10px.
  - **Rectangle:** a portrait 2:3 shape with an 11% radius, showing head and shoulders. It is used in the header, the favourites strip, rows and profiles.
- **Panels and message boxes:** 10px radius.
- **Buttons:** 8px.
- **Fields and segmented controls:** 6px.
- **Checkboxes:** 4px.
- **Sheets:** 16px; on the phone, only the top corners are rounded.

The iOS look uses system pills and 14px grouped corners.

## Components

### Conversation header
A blurred tint bar with a back button, the character's avatar, and the character's name over the chat name. Tapping the avatar opens the stage on a phone, and the profile on wide layouts, where the stage has its own toggle. Tapping the name opens the character's chats and search. Trailing tools open the AI configuration sheet and, on wide layouts, toggle the side pane.

### Messages
- **Flat (theme default for many themes):** AI text has no box. The user's own messages get a user-tint box with a border, indented 44px, because there is no avatar to tell turns apart.
- **Bubbles:** every message gets a box: AI messages in the AI tint, the user's in the user tint, each with a 10px radius and a border.
- **Document:** no boxes, names or avatars. The user's own text gets a 2px left rule in the italics colour.
- Group chats show avatar and name only where the speaker changes.
- Message details (timestamp, message number, generation time) appear when the theme enables them.
- Rich content renders as SillyTavern renders it: HTML panels, tables, code blocks, `<details>`, images and reasoning blocks, inside tint boxes.

### Status lines
A 44pt bar directly below the header, in the same tint and with its border line: the extension's icon, the text on one line, and an arrow. Unfolded, every line has its extension's name above the text, and more than about five scroll.

### Swipe bar
A 44pt tint panel docked above the composer with previous, counter (`1/3`), next and **New**. New is in the quote colour, and it is the only way to get another reply: there is no Regenerate and no Continue. When the chat waits for a reply and nothing is being written, **Get a reply** takes the bar's place.

### Failed replies
A card at the end of the chat: the danger colour as a thin border and a light wash over Blur Tint, a warning sign, **No reply came back** or **The reply failed**, the reason, and a 44pt **Try again**. It leaves with the next reply, message or chat.

### Quick Replies
One or two pinned replies sit beside the swipe bar as icon or short-label buttons. A tray button opens the full set as a sheet, with nested sets as drill-in lists.

### Composer
A tint panel holding:
- the ≡ menu button
- a field with a 1px border
- the paper-plane send button, in the text colour, which turns into Stop in the quote colour during generation.

Return inserts a newline. A key row above the keyboard offers `*…*`, `"…"`, `/` and `{{ }}`. Slash commands and macros autocomplete in a compact list with the command in mono and the quote colour.

### Sheets and menus
Sheets, menus and toasts are tint panels with a border. Sheets open from the bottom on the phone and float centred on wide layouts.

### Settings controls
Square checkboxes as in SillyTavern, filled with the text colour and a dark tick. Segmented controls use 6px corners. Rows that SillyTavern owns, such as theme, chat style and avatar shape, show their current value and open the matching panel in full SillyTavern.

### Favourites strip and chat rows
Favourites are a strip of avatars (60pt) with names below. Chat rows have a 52pt avatar, the name, the last line of the conversation, the time and an unread dot in the quote colour. Every avatar uses the active avatar shape.

### Full SillyTavern
The live SillyTavern page fills the screen under a small **Back to the app** button. It draws with the same theme, because it is the same page.

## Do's and Don'ts

### Do:
- **Do** read every colour, the blur strength, border, shadow, chat style, message details and avatar shape from the user's active SillyTavern theme.
- **Do** keep 1:1 message text full width, with the character in the header.
- **Do** keep swipes, pinned Quick Replies and the composer together at the bottom.
- **Do** use Noto Sans in the SillyTavern look and follow Dynamic Type.
- **Do** keep SillyTavern's own marks: square checkboxes, ≡ menu, paper plane and gold favourites.

### Don't:
- **Don't** fall back to a generic SwiftUI look in the SillyTavern look. Wolf asked that the app look "more like ST, than a generic SwiftUI app with no context".
- **Don't** put avatars beside every message in 1:1 chats.
- **Don't** add Regenerate or Continue actions. A new swipe replaces both.
- **Don't** hardcode an avatar shape. Round is only the default.
- **Don't** gate core appearance behind payment. The SillyTavern look, the iOS look, every theme and text size are free; only supporter cosmetics are paid.
