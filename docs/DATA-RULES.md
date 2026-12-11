# Data rules

The data facts the bridge relies on, marked confirmed or unconfirmed. The builder confirms facts: a fact moves to Confirmed only after the builder checks it (live call, log line or fixture test) and records how. Detail on each fact: [GOVEE-API.md](GOVEE-API.md).

## Confirmed

- A DreamView rule in `exec-plat/home` has `cmdType` 52, and its `cmdVal` is a JSON string with `feastId`, `opType`, `twoSceneId` and `twoSceneName`. Source: redacted capture, with Effect id 5 and Effect id 61, both `opType` 2.
- `POST /router/api/v1/device/control` on sku `GeneralGroup` (device = feast ID) with `devices.capabilities.dynamic_scene` / `lightScene` and value `{"id":<twoSceneId>,"paramId":0}` switches the Effect. Verified live 2026-12-10 with Effect id 5, no `powerSwitch` needed.
- `/device/scenes` for a `GeneralGroup` lists Effects as `lightScene` options in the form `{"id":N,"paramId":0}`.
- `/device/diy-scenes` and device state return 400 for groups.
- The account token is accepted by `exec-plat/home`. Stored one-click transaction IDs are stale and must be replaced on every replay.
- old fork PR #2 (deleted) validated `twoSceneId` against the group's `lightScene` list before sending it. Since old fork PR #3 (deleted) the list only supplies `paramId` (see Rules). If an `opType` 2 scene can't be set, the bridge powers the feast on with `powerSwitch` and reports a failure (`scene {name} ({id}) not set, powered on instead: ...`, or both reasons if the fallback also fails). An unknown `opType`, or a `cmdVal` with no usable scene, powers the feast on and returns success.
- `/device/scenes` for `GeneralGroup` <feast-id> listed Effect id 5 `{"id":5,"paramId":0}` and Effect id 61 `{"id":61,"paramId":0}` in the live Platform API capture on 2026-12-10. The Govee API side of the scene list is confirmed.
- Feast scene lookup uses `fetch_device_scenes` (no `dynamic_scene` capability check). A failed scene-list fetch is cached as a failure for 5 minutes, so presses in that window send the Effect with `paramId` 0 (since old fork PR #3 (deleted)) instead of using the `powerSwitch` fallback.
- The one-click cache key is `one-click-shortcuts-v2` (old fork PR #2 (deleted)). Cached one-click data from before `cmdVal` was kept lacks the DreamView scene, so the first start after the upgrade fetches `exec-plat/home` fresh.
- The bridge's own end-to-end behavior: a press from Home Assistant goes through the bridge and sets the Effect. The owner confirmed it in production on 2026-12-10 on `govee2mqtt:fork` (main 6e85dd8): One-click A and One-click B set their Effects.

## Unconfirmed

- `opType` values other than 2 (what they mean, and whether they map to `lightScene`).
- Whether every feast needs `powerSwitch` first before `lightScene` is applied. Only one group (<feast-id>) has been tested, and it needed none.
- Whether `paramId` is always 0 for DreamView Effects.

## Rules

- Never hard-code feast or scene IDs. Read them from `cmdVal` and the scene list.
- Use the group's scene list only to get `paramId` for `lightScene`. If the list is empty, failed, negatively cached or lacks `twoSceneId`, still send `{"id":<twoSceneId>,"paramId":0}`. The list never gates the call. (old fork PR #3 (deleted); replaces the old fork PR #2 (deleted) rule that validated `twoSceneId` against the list and fell back to `powerSwitch`.)
- Fall back to `powerSwitch` only when the `lightScene` control call fails, or when Govee returns a 200 whose capability status isn't success. The partial-failure error (`scene {name} ({id}) not set, powered on instead: ...`) is unchanged. (old fork PR #3 (deleted).)
- Keep fixtures redacted: no tokens, keys, emails, device MACs or BLE addresses.
