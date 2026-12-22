<p align="center">
  <img src="docs/icon.png" width="112" alt="LumaClock 图标" />
</p>

<h1 align="center">LumaClock</h1>

<p align="center">
  <b>一只安静停在桌面上的小时钟，始终浮在最上面——包括全屏应用之上。</b>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MITNC--1.0-red.svg" alt="许可证：MITNC-1.0" /></a>
  <img src="https://img.shields.io/badge/Platform-macOS%20%7C%20Windows%20%7C%20Linux-black.svg" alt="平台：macOS、Windows、Linux" />
  <img src="https://img.shields.io/badge/Tauri-2-24C8DB.svg" alt="Tauri 2" />
  <img src="https://img.shields.io/badge/Swift%20AppKit-68%20tests%20passing-F05138.svg" alt="Swift AppKit：68 项测试通过" />
  <img src="https://img.shields.io/badge/Rust%20core-18%20tests%20passing-brightgreen.svg" alt="Rust 核心：18 项测试通过" />
  <img src="https://img.shields.io/badge/UI-React%2019%20%2B%20TypeScript-3178C6.svg" alt="界面：React 19 + TypeScript" />
</p>

<p align="center">
  <a href="README.md">English</a> · <b>简体中文</b>
</p>

---

LumaClock 在桌面上放一只克制、无边框的 `HH:mm:ss` 时钟。它没有标题栏、没有窗口按钮、没有任何多余装饰——只有时间。你可以把它拖到任何位置，拖动任意一条边或一个角来缩放；它始终位于所有窗口之上。六款精选预设，加上颜色、背景、字体与时间格式的完整调节，以及你自己的已保存样式，让它真正属于你的桌面；本地化层让整个界面在英文与简体中文之间即时切换。

同一个产品以两套实现发布，共享同一个版本号与同一套功能：

- **Swift/AppKit（`swift/`）**——原生 macOS 应用。这是在 Mac 上运行 LumaClock 最轻量的方式（CPU 与内存占用明显低于基于 WebView 的版本），也是推荐的 macOS 下载项。
- **Tauri v2（仓库根目录）**——Rust 后端（`lumaclock-core` + `src-tauri`）与运行在系统 WebView 中的 React 19 + TypeScript 界面，支持 **macOS 14+**、**Windows 10/11** 与 **Linux**。

以下功能描述同时适用于两套实现；实现细节除非特别说明，均以 Tauri 项目为准。原生 macOS 应用的独立说明见 [`swift/README.zh-CN.md`](swift/README.zh-CN.md)。

<p align="center">
  <img src="docs/screenshots/zh-appearance-dark.jpg" width="760" alt="LumaClock 外观设置——深色模式，晨雾预设" />
</p>

## 下载安装

已构建好的版本发布在 [Releases](../../releases) 页面。两套实现共享同一个版本号：推送形如 `v2.0.2` 的 `v*` 标签会发布一个标题为 `LumaClock 2.0.2` 的 GitHub Release，同时包含两种 macOS 构建与 Windows/Linux 的 Tauri 构建；带预发布后缀的标签（如 `v2.1.0-beta.1`）会发布为 GitHub 预发布版本。每次推送到 `main` 都会用同一组资源刷新滚动的 `nightly` 预发布版本。

| 平台 | 构建 | 资源 |
| --- | --- | --- |
| macOS（Apple Silicon） | Swift（原生）——推荐 | `LumaClock-2.0.2-macOS-arm64-swift.zip` |
| macOS（Intel） | Swift（原生）——推荐 | `LumaClock-2.0.2-macOS-x86_64-swift.zip` |
| macOS（Apple Silicon） | Tauri | `LumaClock-2.0.2-macOS-arm64-tauri.zip` |
| macOS（Intel） | Tauri | `LumaClock-2.0.2-macOS-x86_64-tauri.zip` |
| Windows（x64） | Tauri | `LumaClock-2.0.2-Windows-x64-setup.exe` |
| Linux（x64） | Tauri | `LumaClock-2.0.2-Linux-x86_64.AppImage` · `LumaClock-2.0.2-Linux-x86_64.deb` |

**macOS**——在 Mac 上建议优先选择 **Swift** 压缩包：它是原生的 AppKit 应用，与基于 WebKit 的 Tauri 构建功能相同，但 CPU 与内存占用更低。解压任意一个压缩包后，把 `LumaClock.app` 拖进「应用程序」文件夹。应用为临时签名（未公证），首次打开请右键点击应用并选择「打开」，或在终端执行：

```bash
xattr -dr com.apple.quarantine /Applications/LumaClock.app
```

**Windows**——运行安装程序；若 SmartScreen 提示未知发布者，选择「更多信息 → 仍要运行」。

**Linux**——给 AppImage 加执行权限后直接运行，或用 `.deb` 安装：

```bash
chmod +x LumaClock-*.AppImage && ./LumaClock-*.AppImage
sudo apt install ./LumaClock-*.deb
```

点击菜单栏 / 系统托盘中的 LumaClock 图标即可打开设置，时钟会出现在主屏幕右上角。

发布包由 GitHub Actions 在 macOS 15（Apple Silicon）、macOS 15 Intel、Windows 与 Ubuntu 22.04 运行器上构建——见 [`.github/workflows/release.yml`](.github/workflows/release.yml)。每次运行在打包前都会执行 Rust 核心单元测试、前端类型检查 / 构建与 Swift 单元测试，对两种 macOS 构建运行运行时诊断，并为每个 Release 附带 `SHA256SUMS.txt`。两套实现并存于 `main`：Tauri 项目位于仓库根目录，Swift 包位于 `swift/` 目录下。

## 为什么选择 LumaClock？

**始终置顶——包括全屏应用。** 时钟是一个无边框、透明、始终置顶的窗口，没有标题栏、没有窗口按钮，也不会占用程序坞或任务栏。在 macOS 上它会加入所有 Space，在其他应用全屏时依然显示，并且不会出现在窗口切换循环中（`canJoinAllSpaces`、`fullScreenAuxiliary`、`stationary`、`ignoresCycle`、`hidesOnDeactivate = false`）。在 Windows 上它是一个不抢焦点的工具窗口（`WS_EX_TOOLWINDOW`、`WS_EX_NOACTIVATE`），点击时钟不会夺走你正在使用的应用的键盘焦点。在 Linux 上它是一个不占任务栏、始终置顶的窗口。

**钟面之上，别无他物。** 时钟窗口创建时处于隐藏状态，直到界面测量出自身尺寸并上报给后端后才显示——位置、尺寸与首次绘制一次完成，不会先在错误尺寸下闪一下。设置窗口是独立窗口，只在首次打开时才创建。

**拖动即移动，拖边即缩放。** 按住钟面即可移动到任意位置（光标变为抓取手势，窗口使用系统原生拖动）；四条边与四个角共 8 个隐形拖拽区覆盖在可见的胶囊边缘上，围绕对侧锚点把字号在 14–160 pt 之间等比缩放。鼠标一移到边框上，光标立即变成对应的缩放箭头（无需先点击）。尺寸会被限制在屏幕可视范围内，新的字号也会被记住。

**九个预置位置，跟随当前显示器。** 在「设置 → 通用 → 位置」中，九个预置位置以 3 × 3 的屏幕缩略图呈现——四角、四边中点与正中央，当前所在位置会高亮显示，点击即可移动。连接多台显示器时，时钟只会在它当前所在的那块屏幕上移动，旁边还会标出当前显示器名称；右键快捷菜单的「移动到位置」提供同样的九个位置。自由拖动随时生效。位置跨启动保留，显示器被拔掉后会被重新钳制回可用区域。

**六款精选风格，无限自定义。** 从晨雾、极简、暖阳、霓虹、纸感、墨黑开始，再调节文字颜色（22 个常用色板）、背景样式（透明、毛玻璃或纯色）、底色（18 个常用色板）、着色强度、不透明度、圆角、投影与辉光。自定义取色器可选任意颜色，点击十六进制色值还能打开 RGB / 十六进制编辑器，精确输入 0–255 的红绿蓝数值。自定义颜色会追加到预置色板之后（每行最多保留最近 20 个），下次一点即用；右击已保存的色块即可移除，当前正在使用的颜色色块会固定在原处不可移除。任何手动外观调整都会把当前风格标记为「自定义」；时间与行为设置则不会清除当前预设。

**把喜欢的搭配保存成自己的样式。** 把时钟拖到顺手的位置、调好颜色、字体、字号、背景与辉光之后，在外观 →「我的样式」点击「将当前保存为样式」并起个名字即可。LumaClock 会完整记录当前外观——文字颜色、底色、背景样式与着色强度、字体（包括选定的系统字体）、字重、字号、字距、圆角、投影、辉光，以及时钟在屏幕上的位置。保存的样式会以预览卡片的形式出现在精选预设下方：试过其他预设后，点击卡片即可一键切回；右击卡片可以用当前外观更新、重命名或删除；右键快捷菜单的「外观预设」子菜单里也能直接切换。最多保留 12 个样式（超出时丢弃最早的），并且「恢复默认设置」不会删除它们。

**有品味的字体系统。** 八款精选字体均带实时示例：系统圆体、系统无衬线、系统等宽、Avenir Next、DIN Alternate、Futura、Georgia 与 Didot；此外还提供**系统字体**入口，可在弹层中搜索并预览本机安装的全部字体家族（通过 `fontdb` 枚举，每行都有 `19:22` 实时示例）。最近使用过的 20 个系统字体会以标签形式记在下方，一点即可切回，右击标签可将其移除。字重选项会根据当前字体（包括任意系统字体）实际提供的字重自适应，字号与字距各有一条滑杆。

**浮光——时间如流水。** 应用图标、设置页预览与托盘图标共用同一枚开口表盘秒表标志：带钩状流光尾迹，左侧五道横线化作随水波起伏的波纹，把开口填满——中间三条略长、上下各一条略短，在开口内上下居中、与上下开口的间距相等——以紫到青的渐变描边在透明底上呈现——没有卡片底、没有圆角方块——像时间从表盘边流过。设置页每个侧边栏标签也换上了同风格的线性图标——外观是水面上的日出（浮光跃金），字体是手绘的「A」，时间是流动的秒表，通用是三条滑杆。

**首帧即跟随系统外观。** 外观预览的深色 / 浅色切换器默认选中系统当前的外观，并在系统外观变化时实时跟随，直到你手动选择其中一侧。

**时间由你定义。** 支持 24 小时制与 12 小时制、显示或隐藏秒、冒号闪烁、日期与星期。日期文本和辅助功能描述跟随界面语言，窗口会围绕当前显示内容自动调整大小。

**默认英语，内置简体中文。** 全新安装默认使用英语；在「设置 → 通用 → 语言」中切换为简体中文后立即生效——侧边栏、控件、原生托盘与快捷菜单、托盘提示、窗口标题、日期格式与辅助功能文案全部无需重启即可更新。

**安静、本地。** 不联网、无统计、无账号、不需要任何特殊权限。单个对齐整点边界的计时器驱动钟面：显示秒或开启冒号闪烁时每秒一次，隐藏秒且关闭冒号闪烁时每分钟一次。可见输出未变化的计时会直接跳过，窗口隐藏时计时器自动暂停。钟面是与设置页预览共用的小型 React 组件；设置窗口首次打开时才创建，关闭时隐藏而不销毁，因此再次打开是即时的。原生毛玻璃由系统提供（macOS 的 vibrancy、Windows 的 Acrylic）；Linux 上的毛玻璃背景使用半透明填充，不提供原生模糊。

## 风格预设

| 预设 | 观感 | 背景 | 字体 | 适合场景 |
| --- | --- | --- | --- | --- |
| **晨雾 Mist** | 暖白数字，柔和毛玻璃 | 毛玻璃，55% 深色着色 | 系统圆体 · 半粗 | 日常使用，适配各种壁纸 |
| **极简 Minimal** | 纯白数字，无任何底衬 | 透明 | 系统圆体 · 中等 | 简洁桌面与深色壁纸 |
| **暖阳 Amber** | 琥珀色数字，带柔和光晕 | 透明 | Avenir Next · 半粗 | 温暖、低调的桌面氛围 |
| **霓虹 Neon** | 薄荷色数字，霓虹辉光 | 透明 | 系统圆体 · 粗体 | 深色壁纸与活泼风格 |
| **纸感 Paper** | 奶油色衬线数字，深色卡片 | 纯色，94% 暖炭色 | Georgia · 常规 | 阅读型或复古桌面 |
| **墨黑 Ink** | 近黑色 DIN 数字 | 透明 | DIN Alternate · 粗体 | 浅色壁纸 |

## 系统要求

- **macOS 14 Sonoma 或更高版本**（Apple Silicon 或 Intel）。Swift 构建只需要 Xcode 命令行工具；Tauri 构建从源码编译时需要下方的工具链。下载预构建版本无需任何额外依赖。
- **Windows 10 或 11（x64）**，需要 Microsoft Edge WebView2 运行时——Windows 11 与当前版本的 Windows 10 已预装。
- **Linux（x64）**，需要 WebKitGTK 4.1 与支持 AppIndicator 的托盘宿主（GNOME 需要安装 AppIndicator 扩展）。Debian / Ubuntu 可执行：

  ```bash
  sudo apt install libwebkit2gtk-4.1-0 libayatana-appindicator3-1 librsvg2-2
  ```

- **从源码构建 Tauri 版本：** Node.js 20.19+（推荐 22 LTS）、npm 以及当前稳定版 Rust 工具链。Debian / Ubuntu 还需安装构建依赖：

  ```bash
  sudo apt install build-essential curl wget file libssl-dev libxdo-dev \
    libwebkit2gtk-4.1-dev libayatana-appindicator3-dev librsvg2-dev patchelf
  ```

- **从源码构建 Swift 版本：** macOS 14+ 与 Xcode / Xcode 命令行工具（Swift 6 工具链，无第三方依赖）。

## 快速开始

Tauri 版本（所有平台）：

```bash
git clone <repository-url> LumaClock
cd LumaClock
npm install

# 开发模式（Vite 开发服务器运行在 127.0.0.1:1420，同时启动调试版应用）
npm run tauri dev

# 为当前平台构建发布包
npm run tauri build
```

原生 Swift 版本（macOS）：

```bash
cd swift
make app            # 构建 swift/dist/LumaClock.app（ad-hoc 签名）
make run            # 构建并打开应用
make test           # 68 项 Swift 单元测试
make diagnostics    # 对构建后的应用执行 102 项运行时检查
```

两种构建也都可以在仓库根目录下驱动：

```bash
make app              # Tauri：src-tauri/target/release/bundle/macos/LumaClock.app（ad-hoc 签名）
make run              # 构建并打开 Tauri 应用
make swift-app        # Swift：swift/dist/LumaClock.app（ad-hoc 签名）
make swift-run        # 构建并打开 Swift 应用
make test             # Tauri 核心测试 + 前端构建，然后在 macOS 上运行 Swift 测试
```

首次启动后，菜单栏 / 系统托盘会出现一个小图标，浮动时钟会停在主屏幕右上角。

> **关于签名：** 本地 macOS 构建使用 ad-hoc 签名，足以在本机运行。如需分发给其他用户，请改用 Developer ID 证书签名并完成公证（notarization）；Windows 安装包也建议签名以避免 SmartScreen 提示。

## 使用方法

| 操作 | 手势 |
| --- | --- |
| **移动时钟** | 按住钟面拖动。鼠标移到钟面上会变成抓取手势。 |
| **缩放时钟** | 鼠标移到任意一条边或角上，光标会立即变成对应的缩放箭头，再拖动即可；字号在 14–160 pt 之间等比缩放。 |
| **快捷菜单** | 右键（或 Control + 点击）时钟，或右键菜单栏 / 托盘图标。 |
| **打开设置** | 左键点击菜单栏 / 托盘图标；或在快捷菜单中选择「打开设置…」；或再次启动 LumaClock（单实例）。 |
| **关闭设置** | 点击关闭按钮或按 `⌘W` / `Alt+F4`，LumaClock 会继续运行。 |
| **锁定位置** | 「设置 → 通用 → 锁定位置」或快捷菜单。锁定后无法移动与缩放，但右键仍可打开菜单解锁。 |
| **移动到预置位置** | 快捷菜单 →「移动到位置」选择九个位置之一，或点击「设置 → 通用 → 位置」中的 3 × 3 网格。时钟会在它当前所在的显示器内移动。 |
| **保存与切回样式** | 设置 → 外观 →「我的样式」→「将当前保存为样式」，或在时钟上右击 →「外观预设」→ 选择已保存的样式。右击样式卡片可用当前外观更新、重命名或删除。 |
| **退出** | 快捷菜单 →「退出 LumaClock」；设置窗口聚焦时也可按 `⌘Q`。 |

在 macOS 上，LumaClock 以仅菜单栏代理（`LSUIElement`）方式运行，因此没有程序坞图标，也不会出现在 `⌘Tab` 切换器中；在 Windows 与 Linux 上它驻留在系统托盘，时钟不占任务栏。关闭设置窗口不会退出应用。时钟位置会被限制在当前屏幕的可用区域内，不会掉到菜单栏或任务栏下面找不到；跨启动都会记住上次的位置。设置窗口聚焦时，macOS 菜单栏会提供 **LumaClock**（关于、设置 `⌘,`、隐藏、退出 `⌘Q`）、**编辑**（撤销、剪切、复制、粘贴、全选）与 **窗口**（关闭 `⌘W`、最小化 `⌘M`）菜单。

## 深度链接与命令行

LumaClock 注册了 `lumaclock://` URL 协议（macOS 通过 `CFBundleURLTypes`；Windows 与 Linux 通过 deep-link 插件）：

| 链接 | 效果 |
| --- | --- |
| `lumaclock://settings` | 打开（或聚焦）设置窗口 |
| `lumaclock://preset/<id>` | 应用精选预设——`mist`、`minimal`、`amber`、`neon`、`paper` 或 `ink` |
| `lumaclock://reset-position` | 把时钟移回当前显示器右上角的位置 |

```bash
open "lumaclock://preset/neon"      # macOS
LumaClock "lumaclock://settings"    # 也可以直接作为命令行参数传入
```

链接在冷启动和运行中都有效；再次启动应用时参数会被转发给正在运行的实例（单实例）。

程序同时支持与原 Swift 版本一致的自动化参数：

| 参数 | 效果 |
| --- | --- |
| `--settings`、`-s` | 启动时打开设置窗口 |
| `--tab <appearance\|typography\|time\|general>`（或 `--tab=…`） | 选中设置页的对应标签 |
| `--diagnostics` | 对真实应用执行无界面 PASS/FAIL 检查，并以 `0`/`1` 退出 |
| `--render <dir>`（或 `--render=…`） | 用真实 WebView 把设置页各标签与悬浮时钟渲染成 PNG（macOS） |
| `--profile <seconds>`（或 `--profile=…`） | 测量稳态 CPU、唤醒次数与内存占用；可选 `--profile-label <名称>` 与 `--profile-close-settings`（macOS） |
| `--export-icon <path>`（或 `--export-icon=…`） | 将 1024 × 1024 应用图标 PNG 写入指定路径后退出 |

`--diagnostics`、`--render` 与 `--profile` 始终使用临时数据目录运行，不会读取或修改你真实的偏好设置、已保存样式与窗口位置。

```bash
LumaClock --diagnostics
LumaClock --render /tmp/lumaclock-render
LumaClock --profile 10 --settings --profile-close-settings
LumaClock --export-icon /tmp/lumaclock-icon.png
```

## 界面截图

| 外观——深色 | 字体 |
| --- | --- |
| ![外观标签页，深色模式](docs/screenshots/zh-appearance-dark.jpg) | ![字体标签页，深色模式](docs/screenshots/zh-typography-dark.jpg) |
| **时间** | **通用与语言** |
| ![时间标签页，深色模式](docs/screenshots/zh-time-dark.jpg) | ![通用标签页，深色模式](docs/screenshots/zh-general-dark.jpg) |

<p align="center">
  <img src="docs/screenshots/zh-appearance-ink.jpg" width="760" alt="墨黑预设：深色界面与浅色桌面预览" />
</p>

截图由构建后的 React 前端渲染。英文界面截图见 [README.md](README.md)。

## 设置说明

| 标签页 | 可调节内容 |
| --- | --- |
| **外观** | 六款风格预设；**我的样式**——把当前外观（颜色、字体、字号、背景、辉光与时钟位置）保存为命名样式，最多 12 个，点击应用，右击可用当前外观更新、重命名或删除；文字颜色（22 个预置色板 + 最多 20 个已保存的自定义颜色）；背景样式（透明、毛玻璃或纯色）；底色（18 个预置色板 + 最多 20 个已保存的自定义颜色）；自定义取色器与 RGB / 十六进制编辑器（点击十六进制色值打开）；着色强度或不透明度；圆角（0–44 pt）；投影与辉光强度（0–100%）；预览背景默认跟随当前系统外观，手动选择深色或浅色后停止跟随（保存或应用已保存样式时会回到系统设置）。 |
| **字体** | 八款精选字体与实时示例；「系统字体」入口可搜索并选择本机安装的全部字体家族（选择会跨启动保留，重新点击精选字体卡片即可切回）；最多 20 个最近使用的系统字体以标签形式展示（一点切换，右击移除）；只列出当前字体实际提供字重的字重选择器；字号（14–160 pt）；字距（−1.0 至 +6.0 pt）。 |
| **时间** | 24 小时制或 12 小时制；显示秒；冒号闪烁；显示日期；显示星期。 |
| **通用** | 语言（English / 简体中文）；时钟不透明度（35–100%）；锁定位置；当前显示器的九个预置位置（3 × 3 网格，高亮当前位置并标出当前显示器）；登录时自动启动；恢复默认设置；退出应用。 |

一些值得了解的行为：

- **自定义外观：** 修改任意外观控件会清除当前预设与当前选中的样式，并显示「自定义」标记；选择系统字体同样视为自定义外观，重新点击任意精选字体卡片即可切回该预设的字体。修改时间、语言、不透明度或锁定状态会保留当前预设或当前样式。
- **我的样式：** 点击「将当前保存为样式」会记录当前外观以及时钟当前在屏幕上的位置，并把新样式标记为当前样式。应用样式会一次性还原全部外观与位置，并取消精选预设的选中状态；选择精选预设则会取消当前样式的选中状态。最多保留 12 个样式（保存第 13 个时丢弃最早的一个），列表按保存顺序从旧到新排列，各卡片的右击菜单可以用当前外观与位置更新该样式、重命名或删除；删除当前样式不会改变时钟此刻的外观。「恢复默认设置」会保留已保存的样式（仅清除选中状态）。保存样式或切换到已保存的样式时（无论是点击卡片还是从快捷菜单选择），预览的深色 / 浅色切换器还会回到当前系统外观，并重新跟随系统外观变化——已保存的样式不会强制指定背景；精选预设仍会选择适合自身风格的背景（如墨黑 → 浅色）。
- **自定义颜色：** 用自定义取色器选色，或点击色值打开 RGB / 十六进制编辑器精确输入数值后，颜色会追加到同一行的预置色板之后（文字颜色与底色各自独立记录）。预置色板不会被移除；重复选择已保存的颜色会把它移到末尾；每行只保留最近使用的 20 个自定义颜色。右击任意已保存的自定义色块并选择「移除颜色」即可删除；当前正在使用的颜色色块不可移除，移除其他色块也不会改变时钟当前颜色。
- **最近使用的字体：** 通过「系统字体」选过的字体会记在弹层下方的「最近使用」区域（保留最新、重复选择会移到末尾、最多 20 个）。点击标签即可切回，右击并选择「从最近使用中移除」即可删除，移除不会改变当前正在使用的字体。
- **恢复默认设置：** 恢复晨雾预设以及所有时间与行为默认值，但会保留你选择的语言、已保存的自定义颜色、已保存的样式、最近使用的系统字体与时钟当前位置。
- **登录时自动启动：** 使用系统自带的登录项机制（macOS 为 LaunchAgent，Windows 为注册表 Run 项，Linux 为 XDG autostart 条目）。在 macOS 上开启前建议先把 LumaClock 移入 `/Applications`，登录项会更稳定。
- **全屏行为：** 在 macOS 上，时钟始终位于普通窗口与全屏 Space 之上，并加入其他应用的窗口集合，因此三指滑动切换 Space 不会把它扫走；它被限制在屏幕可视区域内，常规使用下不会遮挡菜单栏。在 Windows 与 Linux 上，它是一个无边框、始终置顶、限制在屏幕工作区内的窗口。

## 多语言

- **默认语言：** 英语。全新安装以及缺少 `language` 字段的偏好文件都会解析为英语。
- **即时切换：** 「设置 → 通用 → 语言 → English / 简体中文」。界面会由共享的偏好状态立即刷新；原生托盘与快捷菜单文案也会随同一次变更重建。
- **本地化内容：** 标签页标题与副标题、侧边栏提示、预设名称与描述、字体名称与标签、字重名称、说明文字、对话框、菜单、托盘提示、日期文本（`Dec 21 · Mon` 与 `12月21日 · 周一`）以及辅助功能描述。
- **新增语言：** 界面文案位于 `src/i18n.ts`，原生菜单与托盘文案位于 `src-tauri/src/tray.rs`，语言枚举位于 `crates/lumaclock-core/src/preferences.rs`（`AppLanguage`）；Swift 版本的文案位于 `swift/Sources/LumaClockKit/Models/L10n.swift`。增加枚举项并补齐对应文案，语言选择器就会自动出现新选项。

## 数据与隐私

LumaClock 把所有数据保存在本地，不连接任何外部服务。

- **偏好设置：** Tauri 版本把 `preferences.json` 保存在平台数据目录下 `LumaClock/` 中——macOS 为 `~/Library/Application Support/LumaClock/`，Windows 为 `%APPDATA%\LumaClock\`，Linux 为 `~/.local/share/LumaClock/`——包含 `savedStyles`、`activeStyleID` 以及最近使用的颜色与字体。时钟上次的左上角位置保存在同目录的 `window.json` 中，设置窗口的位置与大小保存在 `settings-window.json` 中。Swift 版本把同样的偏好设置保存在 `com.lumaclock.app` 的 `UserDefaults` 中。
- **网络：** 无。没有统计、崩溃上报、账号或更新检查。
- **权限：** 不申请任何权限。不需要辅助功能、屏幕录制、相机、麦克风或完全磁盘访问权限。
- **彻底重置：** 退出 LumaClock 后删除上述数据目录中的 `LumaClock` 文件夹即可。应用内的「恢复默认设置」会恢复所有设置，但保留当前语言、已保存的自定义颜色、已保存的样式、最近使用的系统字体与时钟位置。

## 项目结构

```text
clock/
├── crates/
│   └── lumaclock-core/            # 纯 Rust 模型——不依赖界面与平台
│       └── src/                   # 偏好设置、预设、已保存样式、色板、颜色、
│                                  # 字体与字重、时间格式化、预置位置与边缘缩放几何、
│                                  # 深度链接与启动参数（18 项单元测试）
├── src-tauri/                     # Tauri v2 后端（lumaclock_lib）
│   ├── src/
│   │   ├── lib.rs                 # 应用装配：插件、深度链接、窗口、托盘、菜单事件
│   │   ├── window.rs              # 时钟 / 设置窗口、位置、窗口框架持久化、边缘缩放、玻璃效果、显示器工作区
│   │   ├── tray.rs                # 托盘图标、原生快捷菜单与 macOS 应用菜单（英文 / 中文）
│   │   ├── commands.rs            # IPC 命令与偏好广播
│   │   ├── store.rs               # ClockPreferences 持久化（preferences.json）
│   │   ├── state.rs               # AppState：存储、保存的窗口原点与设置窗口框架
│   │   ├── diagnostics.rs         # --diagnostics 无界面检查
│   │   ├── render.rs              # --render WKWebView 快照
│   │   ├── profile.rs             # --profile CPU / 唤醒 / 内存探针
│   │   ├── export.rs              # --export-icon 1024 px PNG 导出
│   │   ├── fonts.rs               # 本机字体目录（fontdb）与字重
│   │   └── platform.rs            # 各平台窗口微调（Spaces、不抢焦点等）
│   ├── capabilities/              # Tauri 权限范围
│   ├── icons/                     # 应用、1024 px 导出与模板托盘图标
│   ├── Info.plist                 # macOS 上的 LSUIElement 与 lumaclock:// URL 协议
│   └── tauri.conf.json
├── src/                           # React 19 + TypeScript 前端（Vite）
│   ├── ClockView.tsx              # 悬浮时钟窗口：拖动、边缘缩放、菜单
│   ├── ClockFace.tsx              # 时钟与预览共用的钟面组件
│   ├── SettingsView.tsx           # 设置外壳、侧边栏、预览背景逻辑与标签切换事件
│   ├── PreviewCard.tsx            # 实时预览与深色 / 浅色切换器
│   ├── tabs/                      # 外观、字体、时间、通用
│   ├── components.tsx             # 控件、对话框、取色器、位置网格
│   ├── clock.ts                   # 格式化、颜色、字体栈与示例状态
│   ├── i18n.ts                    # 英文与简体中文文案
│   ├── api.ts / state.tsx / types.ts
│   └── styles.css                 # 浅色与深色主题
├── swift/                         # 原生 macOS 应用（Swift 6，AppKit + SwiftUI 设置页）
│   ├── Package.swift
│   ├── Sources/                   # LumaClock 入口与 LumaClockKit（App、Clock、Models、
│   │                              # Settings、Store、Diagnostics）
│   ├── Tests/LumaClockTests/      # 68 项单元测试
│   ├── Resources/                 # Info.plist、AppIcon.icns、icon_1024.png
│   ├── scripts/                   # build_app.sh、make_icon.sh、render_screenshots.sh
│   ├── Makefile                   # app、run、test、diagnostics、render、icon、clean
│   └── README.md / README.zh-CN.md  # 原生构建说明
├── scripts/set-version.sh         # 统一升级 / 校验两套实现的版本号
├── public/icon.png
├── index.html                     # ?view=clock 与 ?view=settings 入口
├── docs/                          # 图标与截图
├── .github/workflows/release.yml  # 共享 CI：测试、Swift 与 Tauri 构建、Release
├── Makefile                       # 两套构建的根目录目标
├── LICENSE
├── README.md
└── README.zh-CN.md
```

几个让应用保持小巧、行为可预期的设计决定：

- **两套实现，一个版本号。** Tauri 与 Swift 构建并存于 `main`，共享同一个版本号（`scripts/set-version.sh <version>` 会更新所有清单文件，`--check` 在 CI 中校验它们一致）。macOS 同时发布 `-swift` 与 `-tauri` 两个压缩包，Windows / Linux 使用 Tauri 构建。
- **纯核心库。** 所有规则——预设、已保存样式、色板、字重解析、时间格式化、预置位置与边缘缩放几何、深度链接解析与启动参数解析——都放在 `lumaclock-core` 中，不依赖 Tauri 或界面，并配有 18 项单元测试。后端与前端各自镜像同一套规则。
- **后端单一数据源。** `Store` 持有唯一的 `ClockPreferences` 值，并在每次变更时以 JSON 持久化。每次修改都会向两个窗口广播 `preferences-changed`，重建托盘菜单并更新原生玻璃效果，因此时钟、设置页与托盘始终一致。
- **两个视图，一份前端产物。** `index.html?view=clock` 渲染悬浮时钟，`index.html?view=settings` 渲染设置页。时钟窗口启动时隐藏；前端测量出自身尺寸后调用 `resize_clock`，后端随即完成定位（已保存的原点或主显示器右上角）、设定尺寸并显示窗口。
- **关键之处交给原生。** 窗口透明、始终置顶、拖动移动、边缘缩放帧、毛玻璃（macOS vibrancy、Windows Acrylic）、托盘图标与两处原生菜单都由操作系统完成；WebView 只负责绘制钟面与设置界面。
- **一切都随字号缩放。** 内边距、阴影半径、圆角、日期字号与字距都由 `fontSize` 推导，悬浮时钟与设置页预览共用同一套几何。
- **类型安全的本地化。** `src/i18n.ts` 根据语言值构建界面文案；`tray.rs` 以同样方式构建原生菜单文案。
- **自给自足。** 无遥测、无网络请求、无运行时权限；唯一写入的数据就是上述两个 JSON 文件。

## 开发与测试

```bash
# Tauri 版本（仓库根目录）
npm install
npm run tauri dev      # Vite 开发服务器 + 调试版应用
npm run build          # tsc --noEmit && vite build → dist-ui/
npm run tauri build    # 为当前平台构建发布包
cargo test --manifest-path crates/lumaclock-core/Cargo.toml   # 18 项核心单元测试

# Tauri 自动化模式（使用独立临时数据目录，不会触碰真实设置）
BIN=src-tauri/target/release/bundle/macos/LumaClock.app/Contents/MacOS/LumaClock
$BIN --diagnostics                                   # 73 项无界面 PASS/FAIL 检查
$BIN --render /tmp/lumaclock-render                  # 21 张 PNG 快照（macOS）
$BIN --profile 10 --settings --profile-close-settings
$BIN --export-icon /tmp/lumaclock-icon.png

# 原生 Swift 版本（swift/）
cd swift
swift test --disable-sandbox                         # 68 项单元测试
make app && make diagnostics                         # 构建 + 102 项运行时检查
```

| Make 目标 | 作用 |
| --- | --- |
| `make app` | 构建 Tauri 版 macOS 发布应用包并做 ad-hoc 签名 |
| `make run` | 构建并打开 Tauri 版 macOS 应用包 |
| `make dev` | 以开发模式运行 Tauri 应用 |
| `make test` | Tauri 核心单元测试 + 前端类型检查 / 构建，然后在 macOS 上运行 Swift 单元测试 |
| `make test-tauri` / `make test-swift` | 只运行 Tauri 或只运行 Swift 测试 |
| `make swift-app` / `make swift-run` | 构建（并打开）原生 Swift 版 macOS 应用包 |
| `make swift-diagnostics` | 对构建后的应用执行 102 项 Swift 运行时检查 |
| `make clean` | 删除前端、Rust 与 Swift 的构建产物 |

Swift 包在 `swift/Makefile` 中还有自己的目标（`app`、`run`、`test`、`diagnostics`、`render`、`icon`、`clean`）。

**测试覆盖：** 18 项 Rust 单元测试覆盖时间格式化（24/12 小时制、正午与午夜、中英文日期）、边缘缩放几何（锚点、等比缩放、边界钳制、全部 8 个方向的单调性）、预置位置几何（全部九个锚点、精确居中、边距、超大时钟钳制、副屏坐标原点、网格坐标、本地化名称）、偏好设置（默认值、往返序列化、旧版数据兼容、归一化、字重解析、预设隔离、重置语义）、预置色板的完整性与唯一性、最近自定义颜色记录（追加、去重、最多 20 个、移除）、RGB / 十六进制输入解析、字体与字重解析、已保存样式（保存当前外观、切换预设后切回、手动编辑清除选中、原地更新、重命名/删除/12 个上限、归一化与失效 ID 清理、重置后保留）、`lumaclock://` 深度链接解析以及 CLI 启动参数解析。前端在每次 CI 中都会通过 `tsc --noEmit` 类型检查并由 Vite 构建；在 macOS 上 `--diagnostics` 会对真实 Tauri 应用执行 73 项无界面检查。原生 Swift 版本另有 68 项单元测试与 102 项运行时诊断，覆盖同一套功能；完整明细见 [`swift/README.zh-CN.md`](swift/README.zh-CN.md)。

**持续集成与发布：** [`.github/workflows/release.yml`](.github/workflows/release.yml) 会在每次推送到 `main`、推送 `v*` 标签、提交 Pull Request 以及手动触发时运行。测试任务在 Ubuntu 上运行核心单元测试、前端构建与 `scripts/set-version.sh --check`；随后 Tauri 构建矩阵分别在 `macos-15`（arm64）、`macos-15-intel`（x86_64）、`windows-latest`（x64，NSIS 安装包）与 `ubuntu-22.04`（x64，AppImage 与 `.deb`）上产出安装包，同时 Swift 构建矩阵在 `macos-15` 与 `macos-15-intel` 上构建原生应用（运行单元测试，并在 arm64 上运行运行时诊断），然后：

- 推送到 `main` 会刷新滚动的 **Nightly** 预发布版本（`nightly`），包含全部六个资源：两种 macOS 构建（Swift 与 Tauri）以及 Windows / Linux 的 Tauri 安装包；
- 推送形如 `v2.0.2` 的版本标签会发布一个标题为 `LumaClock 2.0.2` 的 GitHub Release，把标签版本号合并进本次构建的 Tauri 配置并写入 Swift 的 `Info.plist`（各平台都会显示正式版本号），并附上 `LumaClock-2.0.2-macOS-<arch>-swift.zip`、`LumaClock-2.0.2-macOS-<arch>-tauri.zip`、Windows / Linux 的 Tauri 资源与 `SHA256SUMS.txt`。带预发布后缀的标签（如 `v2.1.0-beta.1`）会发布为 GitHub 预发布版本。

```bash
git tag v2.0.2
git push origin v2.0.2   # 自动构建并发布 Release
```

Pull Request 只运行相同的测试与构建，不会发布任何内容。发布任务使用内置的 `GITHUB_TOKEN`（`contents: write` 权限），无需配置额外密钥。以后如需发布经过公证的 macOS 版本，可以在应用包构建完成后加入 Developer ID 签名与 `xcrun notarytool` 步骤；现有打包流程使用 `ditto`，会完整保留应用包结构。

> **仓库布局与版本号：** 两套实现并存于 `main`——Tauri 项目位于仓库根目录，原生 Swift 包位于 `swift/` 目录下。它们共享同一个版本号（当前 2.0.2）：`scripts/set-version.sh <version>` 会一并更新所有清单文件、`swift/Resources/Info.plist` 与 `swift/Sources/LumaClockKit/Models/AppInfo.swift`，CI 则校验它们彼此一致。一次发布对应一个标签、一个 GitHub Release，以及两种 macOS 构建与 Windows / Linux 的 Tauri 构建。

## 贡献

欢迎提交 Issue 与 Pull Request。以下约定有助于项目保持一致：

1. 提交 PR 前先运行 `make test`（Tauri 核心测试 + 前端构建，以及在 macOS 上运行 Swift 单元测试）。
2. 新增界面文案时，请同时在 `src/i18n.ts` 与 `src-tauri/src/tray.rs`（Tauri）以及 `swift/Sources/LumaClockKit/Models/L10n.swift`（Swift）中补充英文与简体中文。影响行为的改动通常应同时落在两套实现中，以保持功能同步。
3. 保持时钟窗口无边框、透明、始终置顶且没有多余装饰；窗口层级相关功能放在 `src-tauri/src/window.rs` / `platform.rs`（Tauri）与 `swift/Sources/LumaClockKit/Clock/`（Swift）中。
4. 保持运行时离线、无遥测。
5. 保持 PR 聚焦、便于审阅；小而清晰的改动会更快合并。

提交贡献即表示你同意该贡献以与本项目相同的 MITNC-1.0 条款授权，并确认你有权提交它。

## 许可证

[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-red.svg)](LICENSE)

LumaClock 采用 **MIT + NO CLAUDE License（MITNC-1.0）** 发布，SPDX 标识符为 `LicenseRef-MITNC-1.0`。完整条款见 [LICENSE](LICENSE)。

简要说明：对所有人——**Anthropic, PBC 及其关联公司、代表其行事的人员，以及其爬虫、训练/评估流水线、产品和内部模型除外**——授予 MIT 式的宽松许可（使用、复制、修改、合并、发布、分发、再许可与销售）；对上述排除方保留一切权利。排除条款与保留的文本及数据挖掘权利位于许可证第 2 节，在复制与衍生作品中必须保留。许可证原文与背景说明：[the-shop/mitnc](https://github.com/the-shop/mitnc)。

> **说明：** MITNC-1.0 属于 **source-available（源码可用）** 许可证，而不是 OSI 认证的开源许可证，因为开源定义（OSD 第 5 条）禁止针对特定个人或组织的限制。它由 MIT 许可证衍生而来。以上仅为摘要，不构成法律意见；如有需要请阅读[完整许可证](LICENSE)或咨询专业律师。如果你 fork 本项目，请将 `LICENSE` 中的版权行替换为你自己的名字或组织。

LumaClock 的跨平台版本使用开源软件构建——Tauri、React、Vite 及其依赖（见 `package.json` 与 `Cargo.lock`）；原生 Swift 版本只使用 Apple 框架。提供的字体均为操作系统自带字体。LumaClock 是独立项目，与 Apple Inc. 或 Microsoft Corporation 无关联；macOS 与 Windows 分别是其各自所有者的商标，Linux 是 Linus Torvalds 的注册商标。

---

<p align="center"><sub>由 d3run 构建 · <a href="README.md">Read in English</a></sub></p>
