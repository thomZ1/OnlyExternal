# OnlyExternal
> **测试提醒** · 0.1.0 出现过拔线后内屏未亮的问题。0.1.1 正在复测，请保留可接回的外屏。[恢复说明](docs/recovery.md)


**让 MacBook 开盖时也能只用外接显示器。** 首次连接时确认一次，以后插上显示器就能自动关闭内屏，拔下后恢复。仍可使用内置键盘、摄像头和触控板。

[English](README.md) · [下载 v0.1.1 预览版](https://github.com/thomZ1/OnlyExternal/releases/tag/v0.1.1) · [测试记录](docs/testing.md) · [反馈问题](https://github.com/thomZ1/OnlyExternal/issues)

适用于 Apple 芯片，编译目标为 macOS 13 及以上。使用 macOS 私有显示接口，仅在当前登录会话断开内屏。失去外屏后会请求唤醒显示器，不持续阻止睡眠，也不改变合盖休眠规则。

## 三步开始

1. 保存工作，退出其他控制内屏的软件。接好实体显示器，确认有画面。扩展模式下内屏可以是主屏。镜像模式下请将外屏设为镜像源。
2. 打开应用，点 **试用仅外接屏**。在外屏上看到确认窗口后，15 秒内点 **保持并记住**。没有画面时先等待自动恢复。
3. 下次接入已确认的外屏就能自动切换。拔掉最后一块已确认外屏时应用会尝试恢复内屏。找不到菜单栏 **OE** 时，再次双击应用可以打开控制窗口。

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

[下载 arm64 ZIP](https://github.com/thomZ1/OnlyExternal/releases/download/v0.1.1/OnlyExternal-0.1.1-arm64.zip)，对照 [SHA256SUMS](https://github.com/thomZ1/OnlyExternal/releases/download/v0.1.1/SHA256SUMS) 核验后解压。预览版使用本地临时签名，没有 Apple 公证。若系统阻止启动，可检查源码后使用 Xcode 命令行工具自行编译。

```sh
git clone https://github.com/thomZ1/OnlyExternal.git
cd OnlyExternal
./scripts/build.sh
open build/OnlyExternal.app
```

## 异常恢复

[恢复步骤与诊断命令](docs/recovery.md)

首次使用请在电脑旁测试。没有画面时先等待倒计时结束，再尝试恢复快捷键或重接可用的外屏，选择“恢复内屏并退出”。必要时在外屏上保存工作，注销并重新登录。卸载前先取消登录启动，再恢复内屏并退出。

辅助进程会在主程序异常退出时尝试恢复内屏。私有接口可能随系统升级失效，显示器断电后也可能仍被系统视为在线。仅确认实体显示器，虚拟屏名称过滤无法覆盖所有设备。多外屏和扩展坞请先查看[验证范围](docs/testing.md)。
