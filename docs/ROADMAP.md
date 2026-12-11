# Roadmap

Unbuilt work toward the end goal in [PDR.md](PDR.md). The PR that builds an item moves it to [CHANGELOG.md](CHANGELOG.md).

## M4: Upstream

- Submit the fixes to wez/govee2mqtt: one-click via account token with DIY 400 tolerance, fresh IoT transaction IDs, and DreamView. Leave out the fork-only Dockerfile. Opened as [#772](https://github.com/wez/govee2mqtt/pull/772)/[#773](https://github.com/wez/govee2mqtt/pull/773); awaiting upstream review.
- Watch upstream PR #764, PR #768 and releases after 2026-12-09.

## M5: Return to upstream image

- Before switching back to `ghcr.io/wez/govee2mqtt:latest`, confirm upstream covers one-clicks (account token, fresh transaction IDs) and DreamView feasts. PR #764 alone would bring back the missing one-clicks, the dead buttons and the DreamView problems.

## Other

- Fork-only `Dockerfile` and `.dockerignore`: pin the Rust build stage to a fixed version instead of `rust:1-bookworm`, and add `.cargo-home` to `.dockerignore`, which currently lists only `target` and `.env` (local builds only). Review Low from PR #1.
- Remove the unused `TARGETPLATFORM` argument from the fork-only `Dockerfile`. It only matters for multi-arch builds. Review Low from PR #1.
- `src/undoc_api.rs`: the community-login fallback for one-clicks is written twice. Make it one shared helper. Review Low from PR #1.
- `src/platform_api.rs`: the DIY-scene request tolerates every error, not only the group `400 devices not exist`. Narrow it to that case. Review Low from PR #1.
- Optional: a Home Assistant `rest_command` fallback that starts One-click B through the Platform API if the patched image is ever lost (API key in `secrets.yaml`, never in the repo).
- Investigate DreamView `opType` values other than 2, and whether every feast needs `powerSwitch` first ([DATA-RULES.md](DATA-RULES.md)).

## PR #2 review Lows (remaining)

- No overall deadline per one-click: feasts run one after another, each with a 60-second timeout.
- The v2 one-click cache starts cold after the upgrade, so the first start fetches `exec-plat/home` fresh. Accepted.
- No check that `feastId` in `cmdVal` matches `deviceObj.feast_id`.
- `twoSceneId` doesn't accept a numeric string.
- `scene_by_id` rebuilds `{"id", "paramId"}` instead of sending the scene option's own value.

## PR #3 review findings

- Log at warn (not debug) when the scene list is non-empty but lacks the Effect id, so a stale or mistyped id shows at the default log level (PR #3 review, Info).
