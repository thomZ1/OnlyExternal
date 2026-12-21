# Recovery checklist · 黑屏恢复

1. Keep the lid open. On a first trial, wait 15 seconds. During ordinary use, try **Control + Option + Command + R** and press a key to wake the display.
2. If there is still no picture, reconnect a known working monitor. Open OnlyExternal again from Finder, choose **Restore built-in** and disable automatic switching in **OE**. Quit other apps managing the panel.
3. If necessary, save work on the external display, log out and log in again. This utility changes only the current login session.
4. If you report a failure, include the version, chip family, display connection, lid state and whether the external display was connected when the panel lit up. Review logs for personal data before sharing.

保持开盖。首次试用请等 15 秒，日常使用时试按 **Control + Option + Command + R**，再按键唤醒屏幕。若仍然没有画面，接回可用的外屏，再次打开应用并恢复内屏，在 OE 菜单关闭自动切换。必要时先保存工作，然后注销并重新登录。

## Local diagnostics

These read-only commands assume a per-user installation. If the app is in /Applications, remove the leading tilde.

```sh
~/Applications/OnlyExternal.app/Contents/MacOS/OnlyExternal --status
/usr/bin/log show --last 5m --style compact --predicate 'process == "OnlyExternal" AND eventMessage BEGINSWITH "OnlyExternal"'
```

An online panel does not guarantee visible pixels. Monitor names are included in the status output. The API can change across macOS updates. Stop using the app if recovery is unreliable.
