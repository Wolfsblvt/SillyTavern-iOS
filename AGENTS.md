# Working in SillyTavern-iOS

## Meaning

This repository owns the native iOS/iPadOS companion, not SillyTavern core. Read [Vision](docs/VISION.md), [Direction](docs/DIRECTION.md), [Architecture](docs/ARCHITECTURE.md), [Decisions](docs/DECISIONS.md), and the [project map](docs/PROJECT-MAP.md) for product context; apply the current Leitsatz doctrine and relevant point-of-use Skills.

- The hosted SillyTavern frontend is the behavioral runtime and existing server remains authoritative. Never port Generate, World Info, macros, STscript, or extension orchestration into Swift as a convenience.
- Keep the native everyday experience and the full original SillyTavern interface accessible through one retained runtime; do not silently reduce the selected product to a WebView-only wrapper.
- SillyTavern core is this product's second work surface. Wolf, a SillyTavern maintainer, on 2026-12-17: "do not hesitate to extend, add or update functionality in core SillyTavern. We can do that. Especially if it improves ST as a whole, but also if it makes our live easier for the app. I am a maintainer for a reason. We do not need to add workarounds." When the app needs something SillyTavern lacks, change SillyTavern instead of working around it. Work in a worktree of the local SillyTavern checkout, push the branch to `SillyTavern/SillyTavern` itself, and open a pull request there against `staging` (Wolf, 2026-12-18: "PRs against ST, should go from the main repository."). Follow its `CONTRIBUTING.md`, ESLint and tests, SillyTavern's own principles, and the SillyTavern Skill. Batch core work into separate small pull requests, each testable and reviewable on its own, never one large one; Wolf: "Ideally, you'd batch changes into separate PRs though, not one huge PR. To be testable and reviewable." Keep each core change useful to SillyTavern as a whole and backwards-compatible for its existing users. The app's minimum SillyTavern version follows from the changes it relies on. No other repository is a work surface.
- Treat chat data, hosted URLs, session credentials, and push tokens as private; never commit them or use real personal conversations in tests.
- All functional capabilities are free. Optional Store supporter cosmetics must not affect core behavior, access, compatibility, security, or updates.
- Every text a user can see follows SillyTavern's `st-ui-text` skill: `.agents/skills/st-ui-text/SKILL.md` in SillyTavern's repository. Neutral and concise, SillyTavern's own terms, no reassurance, and no second sentence unless data, cost, privacy or a requirement needs one. List the changed texts before and after in the pull request.
- Build the app from the [ratified design](docs/design/README.md): its mockup, [DESIGN.md](docs/DESIGN.md), [Experience](docs/design/experience.md) and [implementation handoff](docs/design/implementation.md). Refine within that experience freely; a change to the experience itself goes back to Wolf as a rendered alternative.
- Build and test with `./scripts/ci-ios.sh` on macOS with Xcode 27, after `./testing/fixtures/serve-sillytavern.sh` for the connected journey; `./scripts/build-unsigned-ipa.sh` builds the unsigned device app. Without a Mac, the `ios.yml` workflow runs both on GitHub's macOS runners for every pull request and push to `main`, or with `gh workflow run ios.yml --ref <branch>`; the repository is public, so runs are free. Signing and device delivery belong to the Wolf Ops first-party signing lane, never this repository. Test against a disposable SillyTavern with the synthetic fixtures in `testing/fixtures`. [Development](docs/DEVELOPMENT.md) has the details. The design mockup opens with `node docs/design/mockup/serve.mjs`, then http://127.0.0.1:8130/.

## Durable branch

```text
main:
  maintainer integration: direct allowed
  external contributions: PR required
  required pre-integration evidence: none
  required approval/review: none
  resolved conversations: no
  automatic CI: iOS build and test
  automatic retained branch effects: none
  other pre-update evidence: none
```

This is an early, pre-release repository with one maintainer. The first official release or real user reliance moves maintainer work to `PR preferred`.
