# Govee API facts

Facts learned while fixing this bridge. No keys, tokens, emails or device addresses belong here. Which facts are verified is tracked in [DATA-RULES.md](DATA-RULES.md).

## One-click (tap-to-run) data

- There is no public "execute tap-to-run" endpoint. Clients read the undocumented app API `GET app2.govee.com/bff-app/v1/exec-plat/home` and replay each step's `iotMsg` to the device's `GD/...` topic over AWS IoT.
- Each one-click is in `oneClicks[].iotRules[].rule[]`.
- `exec-plat/home` accepts the Govee app account token, the same login govee2mqtt already uses for IoT. The community token is no longer needed.
- `community-api.govee.com` no longer resolves (NXDOMAIN, 2026-12-08). Upstream's one-click fetch signed in there, so tap-to-run scenes went missing. The oneclick patch fetches one-clicks with the account token and falls back to the community login.
- Govee IoT drops commands that reuse an old `transaction` ID, and saved one-clicks carry their original IDs. The transaction patch replaces every `transaction` string with a new `v_<microseconds>` value on each publish, so buttons do something again.

## DreamView feasts and the Effect

- A DreamView step is a rule with `deviceObj.isFeast: true`, `feastType: 13` and `cmdType: 52`. It has no IoT payload (no topic), so upstream skipped it.
- The rule's `cmdVal` is a JSON string, for example:
  `{"feastId":<feast-id>,"opType":2,"twoSceneId":5,"twoSceneName":"<effect-name>","voiceBtnOn":true,"voiceCode":-1,"voiceType":0}`
  This string is the DreamView Effect picked in the Govee app.
- Upstream's struct drops `cmdVal`, so the cache showed it as null. The bridge could only power the feast on, which brings back the last-used Effect.
- Root cause of One-click A replaying the previous Effect: One-click A is Effect id 5. One-click B is Effect id 61 and only looked right by chance.

### How the bridge runs a feast (old fork PR #2 (deleted), old fork PR #3 (deleted))

- `cmdVal` is kept as raw JSON when one-clicks are parsed, so the feast's Effect is no longer lost. `cmdVal` is decoded leniently: a null or invalid value gives a feast with no scene, and never breaks the whole one-click list.
- A rule counts as a feast step when `deviceObj.isFeast` is set and `feastId` is not 0. The `cmdType` 52 entry is found anywhere in the rule list.
- For a feast step with `opType` 2 and a decoded scene, the bridge looks `twoSceneId` up in the device's `/device/scenes` `lightScene` list only to take `paramId` from it, and sends `lightScene` `{"id":<twoSceneId>,"paramId":<from the list, else 0>}` through `POST /router/api/v1/device/control`. Since old fork PR #3 (deleted), the `lightScene` call is sent even when `/device/scenes` is empty, failed or negatively cached, or doesn't list the id; in those cases `paramId` is 0. No `powerSwitch` is sent first. It logs `one-click {name}: setting feast {id} scene {sceneName} ({sceneId}) via Platform API`.
- The scene lookup uses `fetch_device_scenes`, which is `get_device_scenes` without its `dynamic_scene` capability check. Feast groups may not advertise that capability, and without the lookup they would get an empty list. Only `set_scene_by_id` uses `fetch_device_scenes`; `get_device_scenes` keeps the check for other devices.
- A failed `/device/scenes` fetch is cached as a failure for 5 minutes (`negative_ttl`). During that window, presses send the Effect with `paramId` 0 (since old fork PR #3 (deleted)) instead of falling back to `powerSwitch`.
- Since old fork PR #3 (deleted), when the `lightScene` control call for an `opType` 2 scene fails, or Govee returns a 200 whose capability status isn't success, the bridge logs a warning with "falling back to powerSwitch" and turns the feast on, which resumes the last-used Effect. That feast is still reported as failed:
  - If the fallback works: `scene {name} ({id}) not set, powered on instead: {reason}`.
  - If the fallback also fails: `scene {name} ({id}) not set: {reason}; powerSwitch fallback also failed: {reason}`.
- An unknown `opType`, or a `cmdVal` with no usable scene, still powers the feast on with a warning and returns success for that feast.
- If the feast's device, or its `http_device_info`, isn't found, the feast fails with `not found in Platform API devices` (it used to warn and report success).
- Every feast in a one-click runs, even when one fails. Each failure is logged as `one-click {name}: feast {id} failed: ...; continuing`, and one combined error comes back at the end (`one-click {name}: N of M feasts failed: ...`).
- The one-click runner lives in `src/service/one_click.rs`. The IoT steps and the feasts always both run. If both fail, the error is `one-click {name}: IoT steps failed: {iot error}; {feast error}`. An IoT-only failure returns the same error as before, so one-clicks without feasts report what they always did. Any failure makes the HTTP activation return 500.
- The one-click cache key is now `one-click-shortcuts-v2`, so the first start after the upgrade does one fresh `exec-plat/home` fetch.

## Platform API view of a DreamView group

- A DreamView group shows up as sku `GeneralGroup`, with the feast ID as the device (here `<feast-id>`). It is the same object as the feast in the tap-to-run data.
- Capabilities: `powerSwitch`, `brightness`, `colorRgb`, `colorTemperature`, `lightScene`. There is no `dreamViewToggle`.
- `/device/scenes` lists the Effects as `lightScene` options: Effect id 5 `{"id":5,"paramId":0}`, Effect id 61 `{"id":61,"paramId":0}`.
- `/device/diy-scenes` returns `400 devices not exist` for groups, and so does the device state call. The oneclick patch treats the DIY failure as "no DIY scenes". Without it, one failed request discarded the whole scene list for the group.
- `/device/scenes` returns `"msg": null` for app groups, which crashed govee2mqtt at startup (upstream PR #764 fixes it).
- A TV backlight (H6042) exposes no `dreamViewToggle` and has no saved snapshots, so DreamView control only works through the group.

## Verified controls (2026-12-10)

Set an Effect on a group, verified live. The owner confirmed it on the lights:

```
POST https://openapi.api.govee.com/router/api/v1/device/control
Govee-API-Key: <key>
{"requestId":"1","payload":{"sku":"GeneralGroup","device":"<feast-id>",
 "capability":{"type":"devices.capabilities.dynamic_scene","instance":"lightScene",
 "value":{"id":5,"paramId":0}}}}
```

It returned 200 success and switched the group to Effect id 5. No `powerSwitch` was needed.

The live test on 2026-12-10 confirmed that `lightScene` `{"id":N,"paramId":0}` on sku `GeneralGroup` works (HTTP 200, and the owner confirmed it on the lights). Since old fork PR #3 (deleted) the bridge sends this call directly even when `/device/scenes` is empty, failed, or lacks the id, and uses the scene list only to get `paramId`.

Power on a feast (tested by hand 2026-12-10, returned 200 and started the group's last-used Effect):

```
{"requestId":"1","payload":{"sku":"GeneralGroup","device":"<feast-id>",
 "capability":{"type":"devices.capabilities.on_off","instance":"powerSwitch","value":1}}}
```

This only brings back the last-used Effect.

## Bridge HTTP API

`http://<host>:8056`: `/api/oneclicks`, `/api/oneclick/activate/{name}`, `/api/devices`.

Since old fork PR #2 (deleted), `/api/oneclicks` shows each one-click's feasts with the Effect they chose in `feasts[].scene`:

```
"name": "One-Click: Default: One-click A",
"feasts": [{"id": "<feast-id>", "scene": {"opType": 2, "id": 5, "name": "<effect-name>"}}]
...
"name": "One-Click: Default: One-click B",
"feasts": [{"id": "<feast-id>", "scene": {"opType": 2, "id": 61, "name": "<effect-name>"}}]
```

A feast whose `cmdVal` couldn't be decoded shows `"scene": null`.

## References

- wez/govee2mqtt issues #760, #763, #765, #766, #767, #770 (msg null crash), PR #764 (fix), PR #768 (400 variant).
- florianhorner/govee2mqtt-extended #71 (community-api.govee.com NXDOMAIN).
- serjeleone/govee2mqtt (account-token one-clicks and transaction refresh, the source of the approach for the oneclick and transaction patches).
