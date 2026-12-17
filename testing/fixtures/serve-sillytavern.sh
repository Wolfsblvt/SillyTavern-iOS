#!/usr/bin/env bash
# Starts a disposable SillyTavern for the app's tests: SillyTavern with the core changes the app needs,
# the mock model (mock-llm.mjs) and the synthetic characters and chats (seed.mjs). Both servers keep
# running in the background after this script returns; their logs land in artifacts/test/.
#
# Never point this at a real SillyTavern: it clones a fresh copy into ST_DIR and rewrites its defaults.
#
#   ST_DIR       where to clone SillyTavern (default: $RUNNER_TEMP/sillytavern or a temp dir)
#   ST_REPO      the SillyTavern repository to clone (default: Wolfsblvt/SillyTavern, the core PR fork)
#   ST_BRANCHES  branches merged into the tested SillyTavern, in order. Until the core pull requests the
#                app needs (docs/DEVELOPMENT.md, Minimum SillyTavern) land in staging, these are their
#                branches; afterwards this becomes "staging".
#   ST_PORT      SillyTavern's port (default 8011); the mock model listens on 8124
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
ST_DIR="${ST_DIR:-${RUNNER_TEMP:-$(mktemp -d)}/sillytavern}"
ST_REPO="${ST_REPO:-https://github.com/Wolfsblvt/SillyTavern.git}"
ST_BRANCHES="${ST_BRANCHES:-feat/context-send-chat-input feat/theme-updated-event feat/background-changed-event}"
ST_PORT="${ST_PORT:-8011}"
LOGS="$ROOT/artifacts/test"
mkdir -p "$LOGS"

node --version
if [ -e "$ST_DIR" ]; then
    echo "$ST_DIR already exists; this script only prepares a fresh clone." >&2
    exit 1
fi
git clone --quiet --filter=blob:none --no-checkout "$ST_REPO" "$ST_DIR"
cd "$ST_DIR"

read -r -a BRANCHES <<< "$ST_BRANCHES"
git checkout --quiet -B app-test "origin/${BRANCHES[0]}"
if [ "${#BRANCHES[@]}" -gt 1 ]; then
    MERGE=()
    for branch in "${BRANCHES[@]:1}"; do MERGE+=("origin/$branch"); done
    git -c user.name="App tests" -c user.email="app-tests@localhost" merge --quiet --no-edit "${MERGE[@]}"
fi
echo "SillyTavern: $(git rev-parse --short HEAD) from ${ST_BRANCHES}"

npm ci --no-audit --no-fund --loglevel=error
node "$ROOT/testing/fixtures/prepare-sillytavern.mjs" "$ST_DIR"

nohup node "$ROOT/testing/fixtures/mock-llm.mjs" > "$LOGS/mock-llm.log" 2>&1 &
nohup node server.js --port "$ST_PORT" --listen false --browserLaunchEnabled false > "$LOGS/sillytavern.log" 2>&1 &

BASE="http://127.0.0.1:$ST_PORT"
for _ in $(seq 1 90); do
    if curl -fsS "$BASE/version" > /dev/null 2>&1; then break; fi
    sleep 2
done
curl -fsS "$BASE/version"
echo
ST_BASE="$BASE" node "$ROOT/testing/fixtures/seed.mjs"
echo "SillyTavern is ready at $BASE"
