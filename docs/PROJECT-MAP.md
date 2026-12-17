# Project Map

## Meaning

This document orients a new contributor to the repository's current durable structure and identifies natural homes as implementation becomes real. It does not create modules or active Work by describing them.

- [README](../README.md): brief project entrance and current availability.
- [AGENTS.md](../AGENTS.md): repository-specific boundaries and current command entrance.
- [VISION.md](VISION.md): founding product meaning and destination.
- [DIRECTION.md](DIRECTION.md): initial current orientation while workplace owns the implementation plan.
- [ARCHITECTURE.md](ARCHITECTURE.md): runtime, bridge, rendering, trust and notifications.
- [DECISIONS.md](DECISIONS.md): consequential decisions and unresolved specifics.
- [DESIGN.md](DESIGN.md): the accepted visual system, in the portable DESIGN.md format.
- [design/](design/README.md): the ratified app design: the experience, the implementation handoff, and `design/mockup/`, the interactive reference with its own small preview server. The mockup is a design artifact, not app source.
- [DEVELOPMENT.md](DEVELOPMENT.md): build, verification and development starting truth.

The empty code tree is intentional until implementation starts. The first implementation should use a conventional Xcode/SwiftUI layout under an earned product directory (e.g. products/ios), with tests and app-owned bridge resources alongside it. Determine the real project file/tooling through the implementation; do not create empty packages, services or tooling folders merely because native code and JavaScript coexist. Core ST changes belong in SillyTavern's own repository. An operated notification sender, if chosen, requires its own coherent ownership and deployment decision.
