# AGENTS.md

Instructions for coding agents working in this fork of wez/govee2mqtt. Product decisions are in [docs/PDR.md](docs/PDR.md).

## Repo layout

Upstream's Rust layout is kept as is; do not restructure it. `src/` holds the code. `src/service/` holds the Home Assistant, HTTP and IoT services, plus `src/service/one_click.rs`, which runs a one-click's IoT steps and feasts, and `src/service/feast.rs`, which runs its feasts. `src/undoc_api.rs` and `src/platform_api.rs` hold the Govee API clients. Upstream's docs are in `docs/` (ADDON, CONFIG, DOCKER, FAQ, LAN, PRIVACY, SKUS). `scripts/size-check.sh` is the size check. The fork adds product docs in `docs/` and this file.

## Build and test

No host Rust toolchain is needed. Use a Rust container from the repo root:

```
docker run --rm -v "$PWD":/src -w /src rust:1-bookworm cargo build --release
docker run --rm -v "$PWD":/src -w /src rust:1-bookworm cargo test
scripts/size-check.sh
```

The size check only warns. List every warning in the PR report. Build, redeploy and rollback steps on the NAS: [docs/REBUILD.md](docs/REBUILD.md).

## Commit rules

- Keep each fix a self-contained, upstreamable commit: one purpose, based on upstream code, with its tests. Do not mix a fix with fork-only changes.
- Fork-only commits (the `Dockerfile` with a `rust:1-bookworm` build stage) stay separate and are never part of an upstream offering.
- Code conventions: one purpose per file, shared logic in one place, new code in new files rather than growing big ones. Target about 300 lines per source file. Over 500 is a warning, not a failure. Four upstream files are already over 500 lines; do not add to them where a new file will do.
- Never hard-code feast, scene or device IDs. See [docs/DATA-RULES.md](docs/DATA-RULES.md).

## Secrets

Never put secrets in the repo, commits, fixtures, logs or PR text: no Govee API keys, account logins or emails, tokens, `iot.key` or `iot.cert`, device MACs or BLE addresses. Fixtures must be redacted.

## Docs

- A code change updates the docs it affects in the same PR, with a [docs/CHANGELOG.md](docs/CHANGELOG.md) entry worded "Done in PR #X".
- Unbuilt work lives in [docs/ROADMAP.md](docs/ROADMAP.md). The PR that builds an item moves it to the changelog.
- Pointers: [docs/PDR.md](docs/PDR.md) (vision, scope, decisions log), [docs/DATA-RULES.md](docs/DATA-RULES.md) (confirmed and unconfirmed data facts), [docs/GOVEE-API.md](docs/GOVEE-API.md) (learned API facts), [docs/REBUILD.md](docs/REBUILD.md) (NAS build and redeploy).
- Never stop the running govee2mqtt container for diagnostics, and never edit the live cache `/data/govee2mqtt-cache.sqlite` or its `-wal`/`-shm` files. Read-only copies are fine.
