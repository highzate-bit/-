# 绯月蝶舞

使用 Godot 4.7.2 开发的竖屏弹幕射击游戏。驾驶纸燕或星槎，穿过四卷二十关，挑战中首领和关底首领。想在电脑上试玩，可先用 Godot 打开桌面版工程，按 F5 运行。

| 平台 | 版本 | 工程入口 |
| --- | --- | --- |
| Windows 桌面 | 1.15.1 | [桌面版 Godot 工程](output/GhostHive_Overdrive/game/project.godot) |
| 微信与抖音小游戏 | 1.16.0 | [小游戏 Godot 工程](output/Scarlet_MiniGames/social-116/game/project.godot) |
| Google Play 单机版 | 1.16.0 | [单机版 Godot 工程](output/Scarlet_GooglePlay/game/project.godot) · [Android 宿主](output/Scarlet_GooglePlay/android) |

三个版本各自保留完整游戏资源。克隆后，在 Godot 项目管理器中导入所选目录的 `project.godot`，等待首次资源导入完成。主场景均为 `main.tscn`。仓库沿用原目录结构，以保留构建脚本的相对路径。

## 桌面版

按 F 切换自机，方向键选择难度，Enter 或 Z 开始旅程。Tab 打开关卡图录，J 查看飞行手账，F1 进入设置。桌面版还包含经典战役。可在工程目录运行以下命令测试弹幕规则和导出 Windows 资源包，前提是已将 Godot 加入命令行路径。

```powershell
godot --headless --path . --script res://tests/barrage_rules.gd
godot --headless --path . --export-pack "Windows Portable Data" ../Chapter1.pck
```

## 微信与抖音小游戏

在 [social-116](output/Scarlet_MiniGames/social-116) 目录下，`wechat/` 和 `douyin/` 分别是两个平台的可编辑宿主。它们包含启动适配、好友榜、平台接口和运行资源。用相应开发者工具导入含有 `game.js` 和 `project.config.json` 的目录。微信版另含体力机制和开放数据域。

- 直接预览时，在本机填写对应 `project.config.json` 的 `appid`。如需激励视频，在对应 `scarlet-settings.js` 中填写 `rewardedId`。
- 重新构建时，在本机的 `settings.json` 填写各平台的 AppID 和可选广告位 ID。使用 Python 3.9 或更高版本，在 `social-116` 下运行以下命令。将引擎路径替换为本机实际路径。
- 请勿在客户端配置中填入 AppSecret 或上传密钥。更改平台配置后，请在提交前还原个人配置。

```powershell
python -X utf8 tools/build.py --godot "C:\Godot\godot.exe"
```

构建会校验 `sdk/` 下的两个压缩包，并在新的 `build-*` 目录生成两套工程。导入新目录内对应的宿主即可测试。SDK 采用 [Godot Mini Game v0.3.4](https://github.com/AnranS/godot_for_minigame/releases/tag/v0.3.4) 和配套引擎模板。字体已包含在工程内，补充字形时参见 `tools/font/subset.py`。

## Google Play 单机版

此版本独立运行，无广告、好友榜和体力限制。Android 宿主面向 ARM64，最低 Android 8.0。构建需要 Windows、PowerShell 7、JDK 17、Android SDK Platform 36 和 Build Tools 36.1.0。先设置 `JAVA_HOME` 与 `ANDROID_HOME`，再从 [Scarlet_GooglePlay](output/Scarlet_GooglePlay) 运行以下命令，生成未签名的 AAB 和 APK。

```powershell
pwsh -NoProfile -File ./build-play.ps1 -Godot "C:\Godot\godot.exe" -UnsignedOnly
```

Gradle Wrapper 首次运行需要下载依赖。构建输出位于 `android/app/build/outputs/`。正式发布须另行提供原上传密钥。签名材料、用户存档、商店发行包、编辑器缓存和 Godot 可执行文件均未纳入仓库。桌面与小游戏源码中保留的 1.15.1 Android 说明只适用于旧版本，当前单机版使用上方独立工程。

## 第三方声明

[Godot 声明](output/GhostHive_Overdrive/GODOT_NOTICES.txt) · [微信宿主](output/Scarlet_MiniGames/social-116/wechat/LICENSES.txt) · [抖音宿主](output/Scarlet_MiniGames/social-116/douyin/LICENSES.txt) · [小游戏字体](output/Scarlet_MiniGames/social-116/game/fonts/OFL.txt) · [单机版字体](output/Scarlet_GooglePlay/game/fonts/OFL.txt)
