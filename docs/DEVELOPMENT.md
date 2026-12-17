# Development

## Meaning

This guide is the current development entry point. The repository currently contains only the product foundation; no executable code, Xcode project, test target, scheme, signing configuration, or real build command exists yet.

## Start the implementation

Read the root [AGENTS.md](../AGENTS.md), [Vision](VISION.md), [Direction](DIRECTION.md), [Architecture](ARCHITECTURE.md), and decisions. Use a current supported Apple development toolchain with real iOS/iPadOS targets. Local coding agents may author Swift and JavaScript on their ordinary work host, but a real Xcode/Apple SDK route must compile and exercise the app; do not equate Linux Swift syntax checks with iOS build success. Select the existing qualified Apple build/CI route with the responsible local coworkers. No new spend or persistent host changes are assumed.

The first implementation should establish a checked-in reproducible project, deterministic dependency route (prefer native APIs), explicit build/test/run or smoke commands and corresponding instructions here and in AGENTS.md. Use a disposable or explicitly authorized test ST instance and synthetic cards/chats; no private hosted URLs, secrets, APNs signing keys, account tokens or real chat transcripts in fixtures. Never require committing signing credentials.

## Intended verification boundary

Build and exercise genuine familiar chat interactions on a real WebKit/ST instance. Use appropriate simulator/device evidence for adaptive layouts, rendering, keyboard, scrolling, generation, connection failures and mode switching, plus physical device evidence once required for push or system integration. Record what actually works, which ST revision and OS were tested, and which claims remain unobserved. See [Architecture](ARCHITECTURE.md).
