# Rebuild and redeploy

How to build the fork, redeploy it on the NAS, verify it and roll back. Decisions behind it are in [PDR.md](PDR.md).

## Who does what

- The NAS build runs only after the fix PR has passed review, and needs the owner's explicit go.
- The builder builds the image from the NAS host CLI.
- The owner does the Portainer redeploy himself, and also needs to give the go for it.

## Environment (NAS)

- Shell prompt `[~] #`. There is no `nohup` and no `nano`: write files with heredocs and run long jobs as plain background jobs (`cmd > build.log 2>&1 &`).
- Build folder: `<build-dir>`.
- Container: `govee2mqtt`, host networking, volume mounted at `/data`, deployed from a Portainer stack.
- MQTT broker: `<broker-host>:1883`, configured in the stack. No credentials in these docs or the repo.
- Image CMD: `/app/govee serve --govee-iot-key=/data/iot.key --govee-iot-cert=/data/iot.cert --amazon-root-ca=/app/AmazonRootCA1.pem`
- Image tag: `govee2mqtt:fork`, the current production image. It is local only, in no registry. There is no separate rollback tag (the old `govee2mqtt:pr764` was removed on 2026-12-10 after the owner confirmed `govee2mqtt:fork` works).

## Warnings

- Build from the host CLI. Portainer's "Build image" times out (`Network Error`) on the 5 to 10 minute Rust compile.
- Redeploy with re-pull off. The image exists only locally, so a re-pull fails.
- Never stop the running `govee2mqtt` container for diagnostics.
- Never touch the cache `/data/govee2mqtt-cache.sqlite` while the container runs. Editing or deleting it live caused SQLite error 522 (`file truncated`). If the cache ever has to be reset, that needs the owner's go: stop the container first, then remove the cache together with its `-wal` and `-shm` files. Read-only copies of the cache are allowed.

## Build on the NAS

1. Get a checkout of the fork (the reviewed branch or `main`) inside `<build-dir>`. Whether `git` is installed on the NAS is unconfirmed; if not, copy a source archive of the checkout over.
2. From the checkout (the folder holding the `Dockerfile`):

```
[~] # cd <build-dir>/<checkout>
[~] # docker build -t govee2mqtt:fork . > build.log 2>&1 &
[~] # tail -f build.log
```

3. The Dockerfile has a `rust:1-bookworm` build stage, so it compiles from the checkout. No patch files are needed. The first build takes 5 to 10 minutes.
4. Confirm the image exists: `docker images govee2mqtt`. `fork` should be listed.

## Redeploy (the owner, in Portainer)

1. Open the stack and change the image to `govee2mqtt:fork`.
2. Click **Update the stack**, turn **re-pull off**, and deploy.

## Verify

1. `docker logs govee2mqtt 2>&1 | head -1` shows a fresh start time and the build's version string (it embeds the commit hash; the `pr764` image showed `2026.12.09-172748b0`).
2. The logs have no `FATAL` line and reach `Wait ...ms for hass to settle on N entity configs`. N was 57 with one-clicks loaded on `pr764`.
3. On the first start after upgrading to the old fork PR #2 (deleted) build, expect one fresh `exec-plat/home` fetch: the one-click cache key moved to `one-click-shortcuts-v2`. Starts after that reuse the cache.
4. `curl -s http://localhost:8056/api/oneclicks` lists `One-Click: Default: ...` entries. The DreamView ones show `feasts[].scene`: One-click A has feast <feast-id> with `"scene": {"opType": 2, "id": 5, "name": "<effect-name>"}`, and One-click B has feast <feast-id> with `"scene": {"opType": 2, "id": 61, "name": "<effect-name>"}`.
5. In Home Assistant, press **One-Click: Default: One-click A** and check the logs show `one-click One-Click: Default: One-click A: setting feast <feast-id> scene <effect-name> (5) via Platform API`, and that the lights switch to Effect id 5. Then press **One-Click: Default: One-click B** and check for `... One-click B: setting feast <feast-id> scene <effect-name> (61) via Platform API`, and that the lights switch to Effect id 61. Each press must change the Effect from the previous one, not bring back the last-used Effect. The log lines above assume the full one-click name is `One-Click: Default: ...`; check the exact name in `/api/oneclicks`.
6. If the press reports an error with "not set, powered on instead" (for example `scene <effect-name> (5) not set, powered on instead: ...`), the Effect wasn't set and the feast was only powered on, which resumes the last-used Effect. This is a partial failure: HA or the HTTP activation reports an error even though the feast turned on. The log warning before it has "falling back to powerSwitch". This happens only when the `lightScene` control call fails, or when Govee returns a 200 whose capability status isn't success. Since old fork PR #3 (deleted), a missing Effect id, an empty scene list or a failed scene-list fetch is no longer a failure: the bridge still sends the Effect with `paramId` 0 and logs it ("scene id ... is not in the lightScene list ... sending it with paramId 0" at debug, or "scene list ... unavailable" at warn). Record the result for [DATA-RULES.md](DATA-RULES.md).
7. An error `not found in Platform API devices` means the feast isn't among the bridge's Platform API devices.

Expected, harmless log lines:
- `get_device_diy_scenes(GeneralGroup): ... devices not exist` (warning only).
- `<model>_<id> ... Unknown device type` (a BLE-only button, not supported).

## Roll back

There is no separate rollback image. To roll back, build an earlier known-good commit of `main` from a source archive, tagged `govee2mqtt:fork` (see Build on the NAS), and have the owner redeploy it in Portainer with re-pull off. Needs the owner's go.

## Clean up after confirmation

Done on 2026-12-10: the owner confirmed `govee2mqtt:fork` works, and `govee2mqtt:pr764` was removed (`docker rmi govee2mqtt:pr764`).

## Local build on a dev box

No host Rust toolchain is needed. From a checkout of the fork, in a Rust container:

```
docker run --rm -v "$PWD":/src -w /src rust:1-bookworm cargo build --release
docker run --rm -v "$PWD":/src -w /src rust:1-bookworm cargo test
```

The result at the fork baseline: build passes and 32 of 32 tests pass. On the old fork PR #2 (deleted) branch (after the review fixes), `cargo test` passes 66 of 66. To build the image on a dev box: `docker build -t govee2mqtt:fork .`

## Size check

`scripts/size-check.sh [base]` is a warn-only check. It lists `.rs` files changed against `base` (default `upstream/main`): `info` over 300 lines, `WARNING` over 500. It always exits 0. Add the upstream remote first:

```
git remote add upstream https://github.com/wez/govee2mqtt.git && git fetch upstream
scripts/size-check.sh
```

At the fork baseline it warns on `src/platform_api.rs` (1191 lines), `src/undoc_api.rs` (996), `src/service/hass.rs` (772) and `src/service/iot.rs` (543). All four were already over 500 lines upstream. List any new warning in the PR report.
