# Development

## Meaning

This guide is the current development entry point. The repository contains the product foundation and the ratified app design. No app code, Xcode project, test target, scheme, signing configuration, or real build command exists yet. The only runnable thing is the design mockup.

## Open the design mockup

The [ratified design](design/README.md) runs in any current browser through a tiny static server. It needs Node.js and nothing else, with no dependencies to install:

```powershell
node docs/design/mockup/serve.mjs
```

Then open http://127.0.0.1:8130/. An optional first argument changes the port. The server listens on localhost only and serves just the mockup folder. The mockup is the design reference for implementation, not app source.

## Start the implementation

Read the root [AGENTS.md](../AGENTS.md), [Vision](VISION.md), [Direction](DIRECTION.md), [Architecture](ARCHITECTURE.md), decisions, and the [ratified design](design/README.md), including its [implementation handoff](design/implementation.md). Use a current supported Apple development toolchain with real iOS/iPadOS targets. Local coding agents may author Swift and JavaScript on their ordinary work host, but a real Xcode/Apple SDK route must compile and exercise the app; do not equate Linux Swift syntax checks with iOS build success. Select the existing qualified Apple build/CI route with the responsible local coworkers. No new spend or persistent host changes are assumed.

The first implementation should establish a checked-in reproducible project, deterministic dependency route (prefer native APIs), explicit build/test/run or smoke commands and corresponding instructions here and in AGENTS.md. Use a disposable or explicitly authorized test ST instance and synthetic cards/chats; no private hosted URLs, secrets, APNs signing keys, account tokens or real chat transcripts in fixtures. Never require committing signing credentials.

## Intended verification boundary

Build and exercise genuine familiar chat interactions on a real WebKit/ST instance. Use appropriate simulator/device evidence for adaptive layouts, rendering, keyboard, scrolling, generation, connection failures and mode switching, plus physical device evidence once required for push or system integration. Record what actually works, which ST revision and OS were tested, and which claims remain unobserved. See [Architecture](ARCHITECTURE.md).
