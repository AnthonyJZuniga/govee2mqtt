# Fork: patched govee2mqtt for tap-to-run and DreamView

This is a fork of [wez/govee2mqtt](https://github.com/wez/govee2mqtt) that carries upstream PR #764 plus fixes that make Govee tap-to-run one-clicks work again, including DreamView "feasts" with their own Effect, from Home Assistant over MQTT.

What it adds on top of PR #764:

* One-clicks are fetched with the Govee app account token, and the DIY-scene 400 on groups is tolerated.
* Fresh IoT transaction IDs on every one-click replay.
* DreamView feast steps run the Effect the one-click chose. A feast step with `opType` 2 sets that scene through the Platform API `lightScene`, using the group's scene list only to get `paramId` (0 if the list doesn't have it). If the `lightScene` control call fails, or Govee returns a 200 whose capability status isn't success, the bridge falls back to turning the feast on with `powerSwitch` and logs a warning. Every feast in a one-click runs even when one fails.
* `/api/oneclicks` shows each feast's chosen Effect in `feasts[].scene` (for example One-click A: feast <feast-id>, Effect id 5).
* A `Dockerfile` with a Rust build stage (fork-only, for local and NAS builds) and a warn-only size check.

All fixes are meant to go upstream, and this fork goes away once upstream covers them.

* [docs/PDR.md](docs/PDR.md): vision, scope, milestones and decisions
* [docs/REBUILD.md](docs/REBUILD.md): build, redeploy and rollback on the NAS
* [docs/ROADMAP.md](docs/ROADMAP.md) and [docs/CHANGELOG.md](docs/CHANGELOG.md)

---

# Govee to MQTT bridge for Home Assistant

This repo provides a `govee` executable whose primary purpose is to act
as a bridge between [Govee](https://govee.com) devices and Home Assistant,
via the [Home Assistant MQTT Integration](https://www.home-assistant.io/integrations/mqtt/).

## Features

* Robust LAN-first design. Not all of Govee's devices support LAN control,
  but for those that do, you'll have the lowest latency and ability to
  control them even when your primary internet connection is offline.
* Support for per-device modes and scenes.
* Support for the undocumented AWS IoT interface to your devices, provides
  low latency status updates.
* Support for the new [Platform
  API](https://developer.govee.com/reference/get-you-devices) in case the AWS
  IoT or LAN control is unavailable.

|Feature|Requires|Notes|
|-------|--------|-------------|
|DIY Scenes|API Key|Find in the list of Effects for the light in Home Assistant|
|Music Modes|API Key|Find in the list of Effects for the light in Home Assistant|
|Tap-to-Run / One Click Scene|IoT|Find in the overall list of Scenes in Home Assistant, as well as under the `Govee to MQTT` device|
|Live Device Status Updates|LAN and/or IoT|Devices typically report most changes within a couple of seconds.|
|Segment Color|API Key|Find the `Segment 00X` light entities associated with your main light device in Home Assistant|

* `API Key` means that you have [applied for a key from Govee](https://developer.govee.com/reference/apply-you-govee-api-key)
  and have configured it for use in govee2mqtt
* `IoT` means that you have configured your Govee account email and password for
  use in govee2mqtt, which will then attempt to use the
  *undocumented and likely unsupported* AWS MQTT-based IoT service
* `LAN` means that you have enabled the [Govee LAN API](https://app-h5.govee.com/user-manual/wlan-guide)
  on supported devices and that the LAN API protocol is functional on your network

## Usage

* [Installing the HASS Add-On](docs/ADDON.md) - for HAOS and Supervised HASS users
* [Running it in Docker](docs/DOCKER.md)
* [Configuration](docs/CONFIG.md)

## Have a question?

* [Is my device supported?](docs/SKUS.md)
* [Check out the FAQ](docs/FAQ.md)

## Want to show your support or gratitude?

It takes significant effort to build, maintain and support users of software
like this. If you can spare something to say thanks, it is appreciated!

* [Sponsor me on Github](https://github.com/sponsors/wez)
* [Sponsor me on Patreon](https://patreon.com/WezFurlong)
* [Sponsor me on Ko-Fi](https://ko-fi.com/wezfurlong)
* [Sponsor me via liberapay](https://liberapay.com/wez)

## Credits

This work is based on my earlier work with [Govee LAN
Control](https://github.com/wez/govee-lan-hass/).

The AWS IoT support was made possible by the work of @bwp91 in
[homebridge-govee](https://github.com/bwp91/homebridge-govee/).

