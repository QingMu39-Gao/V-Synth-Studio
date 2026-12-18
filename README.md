# V-Synth Studio

面向歌声合成（Vocaloid / UTAU / Synthesizer V 等）工作流的桌面工具，把一次翻调要用的
几件事收在同一个窗口里：

- **工程转换**：在 vsqx / ustx / svp 等工程格式之间转换，并逐项暴露 LibreSVIP 的转换选项
- **视频解析**：粘贴链接解析并下载视频（B 站与 yt-dlp 支持的站点），可单独保存弹幕与字幕
- **音轨分离**：用 UVR MDX-NET 模型分出人声与伴奏
- **人声转 MIDI**：用 GAME 模型把干声扒成 MIDI
- **音频工具**：转换格式、裁剪、变调、变速，以及从视频提取音轨
- **网易云专栏**：搜索歌词、下载 LRC / SRT 与封面
- **文字 PV**：把歌词做成带动态效果的 PV 并导出视频
- **资源库**：工程分享站、免费音源与素材、编辑器 / 声库官网、UTAU 系开源合成工具的
  外链索引

## 系统要求

- Windows 10 / 11（64 位），需要系统自带或已安装的 **Microsoft Edge WebView2 Runtime**
  （文字 PV 与视频预览依赖它）
- Linux：提供 `tar.gz`，需要 WebKitGTK 与 X11 图形会话；尚未在 Linux 实机验证
- macOS：暂不提供构建

## 下载与安装

在 [Releases](https://github.com/QingMu39-Gao/V-Synth-Studio/releases) 下载最新版本：

| 文件 | 用途 |
|---|---|
| `V-Synth-Studio-<版本>-windows-x64-setup.exe` | Windows 安装版，推荐 |
| `V-Synth-Studio-<版本>-windows-x64.zip` | Windows 便携版，解压即用 |
| `V-Synth-Studio-<版本>-linux-x64.tar.gz` | Linux 归档，解压后运行 `V-Synth-Studio/bin/v-synth-studio` |
| `SHA256SUMS` | 上面每个文件的校验值 |

安装版默认装到 `%LOCALAPPDATA%\Programs\V-Synth-Studio`，只对当前用户生效，不需要管理员
权限；开始菜单会创建入口。

校验下载文件（Windows）：

```powershell
Get-FileHash -Algorithm SHA256 .\V-Synth-Studio-2.0.0-windows-x64-setup.exe
```

当前安装包未做代码签名，Windows 可能弹出“未知发布者”提示，可选择“更多信息 → 仍要运行”，
或用 `SHA256SUMS` 核对文件后再安装。

## 首次使用

1. 打开 **设置 → 外部组件**，安装 `LibreSVIP CLI`、`FFmpeg`、`yt-dlp`。它们直接来自上游
   发布包，装好后才会出现在“工程转换 / 音频工具 / 视频解析”页。
2. **音轨分离** 首次运行会下载 Python 运行时与 MDX-NET 模型（约 100 MB）；**人声转 MIDI**
   首次运行会下载 GAME 模型包（约 345 MB）。下载完成后可离线使用。
3. 在 **设置** 里确认输出目录与下载目录，避免默认落到系统盘深处。

## 数据保存位置

发布版不往安装目录写任何东西，配置、日志、缓存、外部组件与模型都放在用户数据目录：

- Windows：`%LOCALAPPDATA%\V-Synth-Studio`
- Linux：`$XDG_DATA_HOME/v-synth-studio`（默认 `~/.local/share/v-synth-studio`）
- macOS：`~/Library/Application Support/v-synth-studio`

便携版同样使用这个目录，所以换一个压缩包解压不会影响已有设置与已下载组件。

## 更新

**设置 → 更新** 会检查新版本并显示更新说明。安装版点“下载并安装”后会静默替换自身，重启
即生效；便携版只会打开下载文件所在目录，需要你手动解压覆盖。

## 卸载

从 Windows 的“设置 → 应用 → 已安装的应用”里卸载（或开始菜单里的卸载入口）。卸载只移除
程序文件，**不会删除**用户数据目录，需要彻底清理时手动删除上面的目录即可。

## 常见问题

- **文字 PV / 视频预览是空白**：缺少 WebView2 Runtime，安装后重开应用。
- **Linux 上界面打不开**：确认已安装 WebKitGTK 与 GTK3，并且运行在 X11（Wayland 会话会走
  XWayland）。
- **外部组件下载失败**：上游托管在 GitHub，网络受限时在 **设置 → 外部组件** 用“本地导入”
  选择手动下载的安装包。
- **升级后设置没了**：检查是否换了 Windows 用户账户——用户数据按账户存放。

## 开发与发布

需要支持 edition 2024 的 Rust。Linux 构建还需：

```bash
sudo apt-get install -y pkg-config libwebkit2gtk-4.1-dev libgtk-3-dev libxkbcommon-x11-dev
```

```bash
cargo run                                    # 调试运行，数据写在仓库 data/
cargo fmt --all --check                      # 格式
cargo clippy --all-targets --locked -- -D warnings
cargo test --locked
```

打包 Windows 产物需要 Inno Setup 6（`ISCC.exe`）：

```powershell
scripts/package.ps1          # cargo build --release --locked + 便携 ZIP
scripts/build-installer.ps1  # 便携目录 + 安装器 dist/...-setup.exe
```

设置 `VSS_SIGN_CERT_PATH` 与 `VSS_SIGN_CERT_PASSWORD` 后，可执行文件在打包前签名，安装器
在构建后签名。发布由 CI 从版本 tag 触发：改 `Cargo.toml`、提交，再标注 tag，工作流会以
`--locked` 重跑检查、构建安装器 / 便携 ZIP / Linux `tar.gz`，并发布 `SHA256SUMS`。发布前
请在与构建机不同的机器上核对校验值、安装启动、上一版升级与卸载流程。

## 第三方声明

### JIZURA 0.10.1

- Copyright (c) 2026 hakoniwa
- 许可证：MIT，文本见 `assets/jizura/LICENSE` 与 `assets/jizura/THIRD_PARTY_NOTICES.md`
- 上游 commit 与 SHA-256：[`assets/jizura/UPSTREAM.md`](assets/jizura/UPSTREAM.md)
- 上游：<https://github.com/852wa/JIZURA>

JIZURA 在运行时从 Google Fonts 加载字体，那些字体仍受各自的许可证约束。

### WebView2 Runtime

Windows 构建需要 Microsoft Edge WebView2 Runtime，它是受 Microsoft 分发条款约束的
系统组件。
