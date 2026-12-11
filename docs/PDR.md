# PDR: patched govee2mqtt (fork)

Product definition hub. Each decision below is one line and points to the doc that holds its detail.

## Vision

A patched govee2mqtt bridge that reliably runs Govee tap-to-run one-clicks, including DreamView "feasts" with their own Effect, from Home Assistant over MQTT. Every fix is offered upstream to wez/govee2mqtt so everyone benefits.

## End goal

The owner runs the upstream image (`ghcr.io/wez/govee2mqtt:latest`) again, because upstream covers one-clicks (account token, fresh transaction IDs) and DreamView feasts. This fork exists until then.

## Scope

- One-clicks fetched with the Govee app account token, tolerating the DIY-scene 400 on groups ([GOVEE-API.md](GOVEE-API.md)).
- Fresh IoT transaction IDs on every one-click replay ([GOVEE-API.md](GOVEE-API.md)).
- DreamView feasts: run the feast's own Effect, handled generally with no hard-coded IDs ([GOVEE-API.md](GOVEE-API.md), [DATA-RULES.md](DATA-RULES.md)).
- Build and redeploy on the NAS ([REBUILD.md](REBUILD.md)).
- Offer all fixes upstream ([ROADMAP.md](ROADMAP.md)).

## Non-goals

- No UI. The bridge is driven from Home Assistant, so there is no DESIGN-RULES doc.
- No new features beyond the fixes above.
- No restructuring of upstream's layout, so the fixes stay easy to upstream.
- Fork-only files (the Dockerfile with a Rust build stage) are never part of the upstream offering.

## Milestones

| # | Milestone | Status |
|---|---|---|
| M1 | Fork baseline: PR #764 plus the oneclick, transaction and dreamview patches as commits (old fork PR #1 (deleted)) | Done (merged) |
| M2 | General DreamView Effect fix (old fork PR #2 (deleted)) | Done (merged) |
| M3 | NAS build and redeploy on `govee2mqtt:fork`, then removal of `govee2mqtt:pr764` | Done (verified in production 2026-12-10) |
| M4 | Upstream submission of the fixes | Opened (#772, #773); awaiting upstream review |
| M5 | Return to `ghcr.io/wez/govee2mqtt:latest` once upstream covers one-clicks (account token, fresh transaction IDs) and DreamView feasts | Not started |

Unbuilt work lives in [ROADMAP.md](ROADMAP.md). What shipped lives in [CHANGELOG.md](CHANGELOG.md).

## Decisions log

All decisions are the owner's.

- 2026-12-10: The DreamView fix handles every DreamView piece generally, with no hard-coded IDs, so it can go upstream for everyone. Detail: [GOVEE-API.md](GOVEE-API.md), [DATA-RULES.md](DATA-RULES.md).
- 2026-12-10: Create the owner's fork with upstream PR #764 (172748b) as main and the three local patches as separate commits in old fork PR #1 (deleted). Detail: [CHANGELOG.md](CHANGELOG.md).
- 2026-12-10: All existing fixes (one-click via account token plus DIY 400 tolerance, fresh IoT transaction IDs, DreamView) go in the upstream offering; the fork's Dockerfile commit (a `rust:1-bookworm` build stage) is fork-only, because upstream's Dockerfile copies a CI-built binary per `.github/workflows/build.yml`. Detail: [ROADMAP.md](ROADMAP.md).
- 2026-12-10: Never stop the running govee2mqtt container for diagnostics. Read-only copies of the cache are allowed. Never edit the live cache `/data/govee2mqtt-cache.sqlite` or its -wal/-shm files. Detail: [REBUILD.md](REBUILD.md).
- 2026-12-10: The NAS build runs only after the fix PR passes review. The builder builds from the NAS host CLI, and the owner does the Portainer redeploy himself. Detail: [REBUILD.md](REBUILD.md).
- 2026-12-10: The new image tag is `govee2mqtt:fork`. The old `govee2mqtt:pr764` stays as the rollback and is removed (`docker rmi govee2mqtt:pr764`) once the owner confirms the new image works. Detail: [REBUILD.md](REBUILD.md).
- 2026-12-10: Code merges, NAS builds and redeploys need the owner's explicit go. Detail: [REBUILD.md](REBUILD.md).
- 2026-12-10: Hold the old fork PR #1 (deleted) merge until old fork PR #2 (deleted) is ready, then merge both. Detail: [CHANGELOG.md](CHANGELOG.md).
- 2026-12-10: Feast Effects send the verified lightScene call (`{id: twoSceneId, paramId from the scene list, else 0}`) directly, even when `/device/scenes` lacks the id; powerSwitch fallback only if the control call fails or Govee returns a non-success capability status. Detail: [GOVEE-API.md](GOVEE-API.md), [DATA-RULES.md](DATA-RULES.md).
- 2026-12-10: `govee2mqtt:fork` confirmed working in production by the owner; `pr764` image removed. Detail: [REBUILD.md](REBUILD.md).
- 2026-12-10: The fork was deleted and re-created clean. Public commits and docs carry no identifying details: no real IDs, device or scene names, IPs, hostnames, NAS paths, or emails other than the owner's GitHub noreply address. Commits are authored as the owner's GitHub noreply identity, and upstream commits hold only the required files.
- 2026-12-10: Upstream plan is two PRs. [wez/govee2mqtt#772](https://github.com/wez/govee2mqtt/pull/772) has the one-click account-token and fresh-transaction-ID fixes. [#773](https://github.com/wez/govee2mqtt/pull/773) runs DreamView feast steps with the chosen Effect and is stacked on #772. Both build on upstream #764 and leave out the change that overlaps #768. The Co-Authored-By trailers are kept. Detail: [ROADMAP.md](ROADMAP.md).
- 2026-12-10: No automatic watcher for the upstream PRs; they are checked by hand. Detail: [ROADMAP.md](ROADMAP.md).
