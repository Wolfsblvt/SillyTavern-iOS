# Working in SillyTavern-iOS

## Meaning

This repository owns the native iOS/iPadOS companion, not SillyTavern core. Read [Vision](docs/VISION.md), [Direction](docs/DIRECTION.md), [Architecture](docs/ARCHITECTURE.md), [Decisions](docs/DECISIONS.md), and the [project map](docs/PROJECT-MAP.md) for product context; apply the current Leitsatz doctrine and relevant point-of-use Skills.

- The hosted SillyTavern frontend is the behavioral runtime and existing server remains authoritative. Never port Generate, World Info, macros, STscript, or extension orchestration into Swift as a convenience.
- Keep the native everyday experience and the full original SillyTavern interface accessible through one retained runtime; do not silently reduce the selected product to a WebView-only wrapper.
- Work on this repository's own source only. Changes in SillyTavern core require an independently authorized, repository-local contribution with the relevant SillyTavern Skill and compatibility tests.
- Treat chat data, hosted URLs, session credentials, and push tokens as private; never commit them or use real personal conversations in tests.
- All functional capabilities are free. Optional Store supporter cosmetics must not affect core behavior, access, compatibility, security, or updates.
- Build the app from the [ratified design](docs/design/README.md): its mockup, [DESIGN.md](docs/DESIGN.md), [Experience](docs/design/experience.md) and [implementation handoff](docs/design/implementation.md). Refine within that experience freely; a change to the experience itself goes back to Wolf as a rendered alternative.
- The repository is private and holds documentation plus the design mockup. No app, dependency bootstrap, build or verification command exists yet. The one run command opens the mockup: `node docs/design/mockup/serve.mjs`, then http://127.0.0.1:8130/. The initial implementation must establish real root commands and update this file and [Development](docs/DEVELOPMENT.md).
