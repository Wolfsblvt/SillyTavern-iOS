# Outside the app: research

## Meaning

Research for the plan of how SillyTavern shows up outside the app: Home Screen, Lock Screen, StandBy, Siri and Shortcuts ([Work room](https://github.com/Wolfsblvt/emergency-meeting/issues/1209)). It records what iOS offers and where it stops, what comparable apps do, and what the app's architecture means for each place. It was gathered by Tessa on 2026-12-20, before any design. It is evidence for the co-design with Wolf, not a decision and not a plan. Nothing here is built.

Apple's statements were read from Apple's own documentation on 2026-12-20; each has its link. Where a claim comes from somewhere else, the text says so. Several blogs describe iOS 27 widget features that Apple's own change list does not contain; they were left out.

## What iOS offers

### Widgets

- **Where they appear.** Small, medium and large on the Home Screen and Today View. Small ones also in StandBy and in CarPlay. Circular, rectangular and inline ones on the Lock Screen. Extra large only on iPad. ([Widgets, HIG](https://developer.apple.com/design/human-interface-guidelines/widgets))
- **Nothing new for iPhone widgets in iOS 27.** Apple's list ends in June 2025 with Liquid Glass rendering and push updates. ([WidgetKit updates](https://developer.apple.com/documentation/updates/widgetkit))
- **A widget is a stored picture, not a running program.** The system keeps rendered views and shows them at the times a timeline names. A frequently viewed widget gets about 40 to 70 refreshes a day, at least about 5 minutes apart. Reloads the app asks for while it is in the foreground don't count. ([Keeping a widget up to date](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date))
- **The widget can ask a server itself,** with a background request, but "may not have enough time to complete". ([Making network requests](https://developer.apple.com/documentation/widgetkit/making-network-requests-in-a-widget-extension))
- **Push updates for widgets** exist since iOS 26 and need an Apple push sender. ([WidgetKit push](https://developer.apple.com/documentation/widgetkit/updating-widgets-with-widgetkit-push-notifications))
- **Buttons and toggles only.** They run an app intent without opening the app. No text field. On a locked device they do nothing until the person unlocks. A tap elsewhere opens the app at a link. ([Adding interactivity](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities))
- **New in iOS 27:** a widget button can run a shortcut the person picks when setting the widget up. ([RunSystemShortcutIntent](https://developer.apple.com/documentation/appintents/runsystemshortcutintent))
- **The system recolours widgets.** With a tinted or clear Home Screen, full-colour pictures are desaturated unless the widget asks to keep them. On the Lock Screen everything is desaturated. ([Widgets, HIG](https://developer.apple.com/design/human-interface-guidelines/widgets))
- **StandBy** shows two small widgets side by side, scaled up, with their background removed, and refreshes them outside the budget. In low light it draws them in one colour with a red tint. ([StandBy and CarPlay](https://developer.apple.com/documentation/widgetkit/adding-standby-and-carplay-support-to-your-widget), [HIG](https://developer.apple.com/design/human-interface-guidelines/widgets))
- **Privacy.** A view marked as sensitive is redacted on a locked device if the person chose that in Settings. A widget extension with Data Protection shows a placeholder for all of its content until the device is unlocked. ([Creating a widget extension](https://developer.apple.com/documentation/widgetkit/creating-a-widget-extension))

### StandBy on the iPhone Duo

- Set down partly folded, like a book or a tent, the Duo "enters StandBy on either the outer or inner display", "even when it's not charging". ([Apple Newsroom](https://www.apple.com/newsroom/2026/09/apple-unveils-iphone-duo/), [iPhone User Guide](https://support.apple.com/guide/iphone/use-standby-iph878d77632/ios))
- Widgets live on StandBy's Modular face. Folded like a book, StandBy uses only that face (User Guide, read through a summary).
- Apple's pages don't say how many widgets the outer screen shows, or in which orientation. A device has to show that.
- The Dynamic Island sits vertically on the side of both displays (Newsroom).

### Live Activities

- **Where.** Lock Screen, Dynamic Island, StandBy, Apple Watch, CarPlay and the Mac's menu bar. ([Displaying live data](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities))
- **Starting** needs the app in the foreground, or an app intent of the kind a control or Siri runs. **Updating and ending** work from the background. No push sender is required for either. (same page)
- **Scheduled start** at a date exists since iOS 26. ([ActivityKit updates](https://developer.apple.com/documentation/updates/activitykit))
- **Limits.** Eight hours active, then up to four more on the Lock Screen. 4 KB of data. Pictures no larger than the presentation. A stale date marks content as outdated. (Displaying live data)
- **Guidance.** For tasks with "a defined beginning and end". No ads. "Avoid displaying sensitive information": show a harmless summary and let a tap reveal the rest. ([Live Activities, HIG](https://developer.apple.com/design/human-interface-guidelines/live-activities))
- Nothing new in iOS 27.

### Controls

Buttons and toggles for Control Center, the Lock Screen's corners and the Action button, since iOS 18. A control runs an app intent or opens the app at a place. ([Creating controls](https://developer.apple.com/documentation/widgetkit/creating-controls-to-perform-actions-across-the-system))

### Siri, Shortcuts and Spotlight

- **App Intents is the way.** SiriKit gives "legacy support"; Apple points to App Intents for Siri AI. ([SiriKit](https://developer.apple.com/documentation/sirikit))
- **Messages is a system domain** since iOS 27: `sendMessage`, `draftMessage`, `editSentMessage`, `unsendMessage`, with conversation, message and person entities. Example: "Send a message to John asking what time the party starts." Apple's sample app for it, UnicornChat, sends messages "to predefined, fictitious unicorn characters" who answer. ([Messages domain](https://developer.apple.com/documentation/appintents/app-schema-domain-messages), [sample](https://developer.apple.com/documentation/appintents/integrating-your-messaging-app-with-apple-intelligence))
- **Custom actions for Siri AI** (`@AppIntent(.tool)`) are a developer preview in iOS 27.3. They work only in development builds and internal TestFlight. In App Store builds "Siri AI understands only actions and content that fit system-defined app schema domains". ([Siri AI Developer Preview](https://developer.apple.com/documentation/appintents/siri-ai-developer-preview))
- **An intent in the background has 30 seconds.** Since iOS 27 `LongRunningIntent` extends that for as long as the intent reports progress. ([LongRunningIntent](https://developer.apple.com/documentation/appintents/longrunningintent))
- **An intent can say where it runs:** background, foreground, or background first and foreground "if conditions permit it" (iOS 26). ([IntentModes](https://developer.apple.com/documentation/appintents/intentmodes))
- **Locked device.** An intent can run while locked, or require an unlock. ([IntentAuthenticationPolicy](https://developer.apple.com/documentation/appintents/intentauthenticationpolicy))
- **Results** can be spoken text plus a small view of the app's own; interactive ones since iOS 26. ([App Intents updates](https://developer.apple.com/documentation/updates/appintents))
- **Spotlight** finds app content given to it as indexed entities; Siri AI searches the same index. (Messages sample)
- **A side-button assistant** for conversational apps exists only in Japan. ([Assistant domain](https://developer.apple.com/documentation/appintents/app-schema-domain-assistant))

### Notifications that look like messages

Communication notifications show the sender's picture large and can pass a Focus or the scheduled summary. They need the Communication Notifications capability and a message intent with a sender. ([Implementing communication notifications](https://developer.apple.com/documentation/usernotifications/implementing-communication-notifications)) Apple describes them for "direct communications"; whether review accepts a fictional sender is not stated.

## What comparable apps do

The evidence here is thin: store pages, help pages and commentary, no usage numbers.

- **Assistants (ChatGPT, Claude, Gemini)** offer launchers: a widget and Lock Screen buttons for a new chat, voice or camera, an "Ask" intent for Siri, Spotlight and the share sheet, and the Action button. None shows a conversation. ([Claude help](https://support.claude.com/en/articles/10263469-use-claude-app-intents-shortcuts-and-widgets-on-ios), [Tom's Guide](https://www.tomsguide.com/ai/forget-siri-google-brings-gemini-widgets-to-iphone), [MacStories](https://www.macstories.net/ios/openai-updates-chatgpt-for-ios-with-customizable-widgets-for-chatgpt-work-and-codex-remote/))
- **Messengers.** People rely on a recent-chats widget as a shortcut past muted groups, and notice when it breaks. ([Apple Community](https://discussions.apple.com/thread/255565587))
- **Character chat apps.** No search found a native widget in Character.AI, Kindroid, Chai or Talkie. That is an absence in search results, not proof.
- **A character with moods on the Home Screen: Duolingo.** Its widget shows the mascot more and more distressed until the lesson is done. Duolingo reports better retention; critics call it a guilt trip. ([Duolingo](https://blog.duolingo.com/widget-feature), [commentary](https://designbuddy.substack.com/p/is-duolingo-unethical))
- **Companion apps that reach out.** A Harvard Business School working paper found manipulative messages when people try to leave in five of six companion apps. They raised use, and left people angry, guilty or "creeped out". ([Harvard Gazette](https://news.harvard.edu/gazette/story/2025/09/i-exist-solely-for-you-remember/), [paper](https://arxiv.org/abs/2508.19258v3))
- **Reading apps.** Small apps put a reading session on the Lock Screen as a Live Activity, or a quote in StandBy. ([Cult of Mac](https://www.cultofmac.com/reviews/reading-time-book-tracker))

## What the architecture means

These follow from [Architecture](../../ARCHITECTURE.md) and [D01](../../DECISIONS.md), [D16](../../DECISIONS.md), [D20](../../DECISIONS.md). They are reasoning, not measurements.

- **A widget has no SillyTavern.** It is a separate process without the page. It can show what the app left for it in a shared container, or what it fetches from the server with a plain request, such as an avatar.
- **The server is often out of reach.** Many instances answer only at home or over a private network. A widget that depends on a fetch would be empty when away. So the app writes a small snapshot while it is open, and the widget draws from that.
- **A chat changes only when the user acts.** No character writes first. With one device the snapshot stays true until the user opens the app again. It goes stale only through another device, such as the desktop, and the widget can't know that.
- **Everything that sends needs the page.** A message from Siri, a Shortcut or a notification's reply field has to load SillyTavern's page in the app's process, open the chat and send there. After the send the existing route takes over: the server finishes the reply and iOS wakes the app for it (D20).
- **Unproven:** whether iOS lets the app start in the background, load the page in a web view without a window, and send within the time an intent gets. Only a device can show it. An intent that moves to the foreground when it has to is the safe form.
- **A Live Activity for a reply fits what exists.** It starts when the user sends, in the foreground. It ends when iOS wakes the app for the finished reply. It can't show the text growing, because the page is suspended meanwhile.
- **What is visible to others.** Notifications never show a reply's text (D20) and the Duo's outer screen never shows messages (D24). A widget, StandBy and CarPlay show whatever a widget shows to everyone near the device. A character's name and picture can be private too.
- **Minimum iOS.** The app targets iOS 18. Widgets, controls, Live Activities, App Shortcuts and communication notifications all work there. The Messages domain and long-running intents need iOS 27.

## Not found or not settled

- How many widgets the Duo's outer screen shows in StandBy, and how a small widget is scaled there.
- Whether App Review accepts communication notifications for a fictional sender.
- Whether the Messages domain requires a result while the reply is still being written, and how Siri words it.
- Usage numbers for any of the comparable features.
