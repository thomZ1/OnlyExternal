# OnlyExternal · MacBook 不合盖关闭内屏

**Use your external monitor with the MacBook lid open.** OnlyExternal is a free, native macOS menu bar app. Confirm a monitor once to switch automatically at your desk, or switch by hand from **OE**.

**接上外接显示器，MacBook 开盖也能只用外屏。** 扩展模式无需先设置镜像。逐台确认实体外屏后可自动关闭内屏，拔掉最后一台可用外屏时尝试恢复。已识别的虚拟屏支持手动切换。

[Download v0.2.0 · Apple 芯片版](https://github.com/thomZ1/OnlyExternal/releases/download/v0.2.0/OnlyExternal-0.2.0-arm64.zip) · [SHA-256](https://github.com/thomZ1/OnlyExternal/releases/download/v0.2.0/SHA256SUMS) · [中文指南](README.zh-CN.md) · [Recovery / 黑屏恢复](docs/recovery.md) · [Test results](docs/testing.md)

**Upgrading from 0.1.x?** Verify each monitor again. Earlier versions could remember multiple outputs after a single confirmation. **从旧版升级需逐台重新确认外屏。** The ZIP is ad-hoc signed and has no Apple notarization. 安装包未经 Apple 公证。

> **Restore the built-in display / 恢复内屏** — Press **Control + Option + Command + R**. During a trial, leave the prompt unanswered for 15 seconds to request automatic recovery. If necessary, reconnect a working monitor and choose **Restore and quit**.

| Controls | Confirm one monitor |
| --- | --- |
| <img src="docs/images/controls-en.png" width="462" alt="Controls"> | <img src="docs/images/trial-en.png" width="438" alt="Confirm one monitor"> |

## Install

Apple silicon · macOS 13+ deployment target · MIT · No third-party dependencies

1. Download the ZIP and checksum above to the same folder. In that folder, run `shasum -a 256 -c SHA256SUMS`. Proceed only if the ZIP reports `OK`.
2. Save your work. Choose **Restore and quit** in the previous version and quit other utilities controlling the panel. Unzip the app and move it to Applications.
3. Open OnlyExternal. macOS may block the downloaded build. You can also [build from source](#build-and-test). Test at the laptop before relying on a dock or remote desktop.

## First use

| Your setup | What to do |
| --- | --- |
| Extended desktop | Leave the laptop as primary if you like. With one external display, it becomes primary when the internal panel disconnects. |
| Mirroring | Use the external monitor as the mirror source, or switch to extended mode first. |
| Multiple monitors | Confirm just the display named in the prompt. Restore the panel and repeat for another monitor. Connect one at a time to choose a specific screen. |
| Virtual desktop | Verify that the remote desktop is usable, then choose **Try turning off…**. Recognized virtual outputs only support manual switching. |
| Built-in display only | Switching is disabled to keep a usable desktop. |

1. Choose **Try external only…** for a physical monitor. The app disconnects the built-in panel for the current login session. Check that you can see and use the external desktop.
2. Click **Keep & remember** on the named display within 15 seconds. A separate helper can request recovery even if the app stops responding during the trial. A display without a stable ID requires confirmation each time.
3. On the next connection, an enabled, verified physical monitor can trigger the switch. Losing the last usable verified output can restore the panel even if an unverified screen remains connected.

## Controls

| Action | How |
| --- | --- |
| Toggle external only | Control + Option + Command + E |
| Restore and keep both screens | Control + Option + Command + R. Automatic switching pauses until a stable change of monitor set or app restart. |
| Choose monitors | Enable **Auto-switch verified displays** in **OE**, then check individual monitors. |
| Reset | **Forget connected displays** clears verification for attached outputs. |
| Launch at login | Move to Applications first. Select **Launch at login**, then approve in System Settings if prompted. |
| Language | Choose English or 简体中文 in the menu or controls. |
| Report an issue | **Copy diagnostics** copies version and display state to the clipboard without monitor names, UUIDs or paths. Review before sharing. |
| Uninstall | Disable launch at login, choose **Restore and quit**, then remove the app. |

Reopen OnlyExternal from Finder if the menu is hidden. The menu reports shortcut conflicts.

## Limits and privacy

- Disconnecting a remote client can leave its virtual display online. Restore the panel before disconnecting. Identification uses display names and can miss some devices. Disable automatic switching for any uncertain output.
- A monitor can report itself active while powered off. Display IDs can change when docking. This utility uses a private macOS API that may change or fail. Recovery is best effort. See the [recovery checklist](docs/recovery.md) and [hardware test scope](docs/testing.md).
- The app keeps display preferences locally. It does not capture the screen, collect telemetry, inspect remote sessions, change brightness, prevent sleep continuously or override lid-close behavior.

## Build and test

With Xcode Command Line Tools installed on an Apple silicon Mac:

```sh
git clone --branch v0.2.0 https://github.com/thomZ1/OnlyExternal.git
cd OnlyExternal
./scripts/build.sh
./scripts/test.sh
open build/OnlyExternal.app
```

The default suite uses simulated displays in a logged-in macOS session. [Hardware checks](docs/testing.md) are separate and change real displays. [Report an issue](https://github.com/thomZ1/OnlyExternal/issues) · [Changelog](CHANGELOG.md) · [License](LICENSE)
