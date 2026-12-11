# Changelog

Append-only history of what shipped. Every PR adds its own entry, worded "Done in PR #X".

## Unreleased

- 2026-12-10: Logged the clean-fork and upstream-PR decisions. Done in PR #1.
- Fork baseline. Done in old fork PR #1 (deleted).
  - Fork main is upstream wez/govee2mqtt PR #764 (172748b: scenes `msg: null` crash fix).
  - `oneclick` patch: one-clicks are fetched with the app account token (community login as fallback), and a DIY-scene 400 on groups is tolerated. (The DIY-scene 400 tolerance was removed when the fork was re-created on 2026-12-10, deferring to upstream #768. The running image, built from the old main 6e85dd8, still has it.)
  - `transaction` patch: fresh IoT transaction IDs on every one-click replay.
  - `dreamview` patch: DreamView (feast) steps in one-clicks are turned on through the Platform API `powerSwitch`.
  - `Dockerfile` with a `rust:1-bookworm` build stage (fork-only, not for upstream).
  - `scripts/size-check.sh`, a warn-only check for source files over 500 lines.
  - Product docs: `docs/PDR.md`, `docs/GOVEE-API.md`, `docs/DATA-RULES.md`, `docs/REBUILD.md`, `docs/ROADMAP.md`, `docs/CHANGELOG.md`, `AGENTS.md`, and a fork section at the top of `README.md`.

- DreamView Effect fix. Done in old fork PR #2 (deleted).
  - One-click parsing keeps `cmdVal` as raw JSON and decodes the `cmdType` 52 feast step into the feast ID and its chosen Effect (`opType`, scene ID, scene name). A null or invalid `cmdVal` no longer breaks the one-click list.
  - Newer `exec-plat/home` fields (`componentId`, `actionType` and others) are accepted as optional.
  - A feast step with `opType` 2 sets its Effect through the Platform API `lightScene` (`{id, paramId}` from the device's scene list), with no `powerSwitch` first. It falls back to `powerSwitch` if the scene can't be set, the `opType` is unknown, or `cmdVal` has no usable scene (see Review fixes below for how failures are reported).
  - Every feast in a one-click runs even when one fails. Each failure is logged, and one combined error (`N of M feasts failed`) comes back at the end.
  - `/api/oneclicks` shows each feast's chosen Effect in `feasts[].scene`.
  - The one-click cache key is now `one-click-shortcuts-v2`, so the first start after the upgrade fetches `exec-plat/home` fresh.
  - New tests: feast parsing from the fixture `test-data/undoc-one-click-dreamview.json`, scene lookup by ID, running all feasts with a combined error, the transaction refresh, and call-recording tests for feast control through the new `FeastControl` trait. `cargo test` passes 66 of 66.
  - **Breaking change for external users of `GET /api/oneclicks`:** `feasts` changed from a list of feast IDs to a list of objects `{id, scene}`, where `scene` is `{opType, id, name}` or null.
  - Review fixes:
    - Partial-failure reporting: if an `opType` 2 scene can't be set and the `powerSwitch` fallback works, the press reports `scene {name} ({id}) not set, powered on instead: {reason}`. If the fallback also fails, the error carries both reasons. A feast whose device isn't found now fails with `not found in Platform API devices` instead of reporting success.
    - The one-click runner moved to `src/service/one_click.rs`. The IoT steps and the feasts always both run. If both fail, the error is `one-click {name}: IoT steps failed: ...; <feast error>`. An IoT-only failure is unchanged.
    - Feast scene lookup uses a new `fetch_device_scenes` without the `dynamic_scene` capability check, so a feast group that doesn't advertise that capability still gets its scene list.
    - Fixture redaction: the `siriEngineId` values in `test-data/undoc-one-click-dreamview.json` are replaced with fake values 1000001 to 1000008.

- DreamView Effect sent directly. Done in old fork PR #3 (deleted).
  - `set_scene_by_id` (`src/platform_api/scene_by_id.rs`) uses the device's `/device/scenes` list only to get `paramId`. It sends `lightScene` (`devices.capabilities.dynamic_scene`) with `{"id":<twoSceneId>,"paramId":<from the list, else 0>}` through the existing `control_device`, even when the list is empty, failed or negatively cached, or doesn't list the id. Nothing is hard-coded; the id comes from the cached one-click data.
  - The live test on 2026-12-10 confirmed this call on sku `GeneralGroup` (HTTP 200, confirmed on the lights).
  - The `powerSwitch` fallback now runs only when the `lightScene` control call fails, or when Govee returns a 200 whose capability status isn't success. The partial-failure error `scene {name} ({id}) not set, powered on instead` is unchanged.
  - New tests: empty list, fetch error, id missing from the list, id in the list (uses its `paramId`), and the built `lightScene` capability. `cargo test` passes 71 of 71.

- 2026-12-10: Verified in production on `govee2mqtt:fork` (main 6e85dd8); One-click A and One-click B set their DreamView Effects. `govee2mqtt:pr764` retired as the rollback image.

- 2026-12-10: Docs/process note (no code change): the fixes were offered upstream as wez/govee2mqtt [#772](https://github.com/wez/govee2mqtt/pull/772) (one-click account token and fresh transaction IDs) and [#773](https://github.com/wez/govee2mqtt/pull/773) (DreamView feast steps with the chosen Effect, stacked on #772).
