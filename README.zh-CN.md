# OnlyExternal · MacBook 不合盖关闭内屏

[下载 / Download for Apple silicon](https://github.com/thomZ1/OnlyExternal/releases/download/v0.1.2/OnlyExternal-0.1.2-arm64.zip) · [SHA-256](https://github.com/thomZ1/OnlyExternal/releases/download/v0.1.2/SHA256SUMS) · [v0.1.2](https://github.com/thomZ1/OnlyExternal/releases/tag/v0.1.2)

**让 MacBook 开盖时也能只用外接显示器。** OnlyExternal 是一款免费开源的 macOS 菜单栏工具。首次确认实体显示器后，再次接入时可自动关闭内屏。你也可以手动切回双屏，继续使用内置键盘、摄像头和触控板。

[English](README.md) · [测试记录](docs/testing.md) · [反馈问题](https://github.com/thomZ1/OnlyExternal/issues)

适用于 Apple 芯片，编译目标为 macOS 13 及以上。使用 macOS 私有显示接口，仅在当前登录会话断开内屏。失去外屏后会请求唤醒显示器，不持续阻止睡眠，也不改变合盖休眠规则。

## 三步开始

1. 保存工作，退出其他控制内屏的软件。接好实体显示器，或在远程客户端确认虚拟屏有画面且能操作。扩展模式下内屏可以是主屏。镜像模式下请将外屏设为镜像源。
2. 打开应用，点 **试用仅外接屏**。在外屏上看到确认窗口后，15 秒内点 **保持并记住**。没有画面时先等待自动恢复。
3. 下次接入已确认的实体外屏就能自动切换。最后一块可用外屏消失时应用会尝试恢复内屏。找不到菜单栏 **OE** 时，再次双击应用可以打开控制窗口。

## 虚拟显示器手动关屏

从 0.1.2 起，已识别的虚拟屏可手动切换。首次选择 **试关内屏**，在虚拟屏上确认后，即可用 **关闭内屏** 或快捷键随时切换。虚拟屏本身不会触发自动关屏。虚拟屏消失后，若没有其他可用输出，应用会尝试恢复内屏。远程客户端断开时虚拟屏可能仍在线，若需要马上亮屏，请先手动恢复。

## 日常使用

| 操作 | 方法 |
| --- | --- |
| 仅外屏与双屏切换 | Control + Option + Command + E |
| 恢复内屏 | Control + Option + Command + R |
| 临时双屏 | 点“恢复内屏”，直到外屏组合变化或应用重启 |
| 每台外屏单独设置 | 在 OE 菜单开启“自动切换已确认的外屏”，再勾选对应外屏。任一已确认且勾选的外屏都可触发切换 |
| 清除记忆 | 点“忘记已连接的外屏” |
| 登录时启动 | 先将应用移入应用程序文件夹，勾选“登录时启动”。需要时在系统设置中批准 |
| 中英文切换 | 在控制窗口或菜单中选 English 或简体中文 |

应用会注册全局快捷键，冲突时菜单会提示。显示器偏好按 UUID 保存在本机，换接扩展坞后可能需要重新确认。没有遥测、录屏、亮度调节或远程会话日志读取。

## 安装

有线拔屏自动点亮内屏已在 M1 Pro MacBook Pro 搭配 G27Q Pro 的环境下复测通过。其他机型首次使用时，请在电脑旁确认恢复正常。

1. 将 [Apple 芯片版 ZIP](https://github.com/thomZ1/OnlyExternal/releases/download/v0.1.2/OnlyExternal-0.1.2-arm64.zip) 和 [SHA256SUMS](https://github.com/thomZ1/OnlyExternal/releases/download/v0.1.2/SHA256SUMS) 下载到同一个目录。
2. 在该目录执行 `shasum -a 256 -c SHA256SUMS`，确认输出 OK 后解压。
3. 退出旧版，将 OnlyExternal.app 移到应用程序文件夹后打开。

安装包使用本地临时签名，未经 Apple 公证，macOS 可能阻止直接打开。也可以查看源码后，使用 Xcode 命令行工具在本机编译同一版本。

```sh
git clone --branch v0.1.2 https://github.com/thomZ1/OnlyExternal.git
cd OnlyExternal
./scripts/build.sh
open build/OnlyExternal.app
```

## 异常恢复

[恢复步骤与诊断命令](docs/recovery.md)

首次使用请在电脑旁测试。没有画面时先等待倒计时结束，再尝试恢复快捷键或重接可用的外屏，选择“恢复内屏并退出”。必要时在外屏上保存工作，注销并重新登录。卸载前先取消登录启动，再恢复内屏并退出。

辅助进程会在主程序异常退出时尝试恢复内屏。私有接口可能随系统升级失效，显示器断电后也可能仍被系统视为在线。请仅确认能看到且能操作的屏幕。虚拟屏按名称识别，无法覆盖所有设备。多外屏和扩展坞请先查看[验证范围](docs/testing.md)。
