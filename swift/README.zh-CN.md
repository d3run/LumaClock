<p align="center">
  <img src="../docs/icon.png" width="112" alt="LumaClock 图标" />
</p>

<h1 align="center">LumaClock</h1>

<p align="center">
  <b>一只安静停在桌面上的小时钟，始终浮在最上面——包括全屏应用之上。</b>
</p>

<p align="center">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/License-MITNC--1.0-red.svg" alt="许可证：MITNC-1.0" /></a>
  <img src="https://img.shields.io/badge/Platform-macOS%2014%2B-black.svg" alt="平台：macOS 14+" />
  <img src="https://img.shields.io/badge/Swift-6.0-orange.svg" alt="Swift 6.0" />
  <img src="https://img.shields.io/badge/Dependencies-none-brightgreen.svg" alt="零第三方依赖" />
  <img src="https://img.shields.io/badge/Tests-68%20passing-brightgreen.svg" alt="68 项单元测试通过" />
  <img src="https://img.shields.io/badge/Runtime%20checks-102%20passing-blue.svg" alt="102 项运行时诊断通过" />
</p>

<p align="center">
  <a href="README.md">English</a> · <b>简体中文</b>
</p>

> **原生 macOS 版本。** 这是 LumaClock 的 Swift/AppKit 实现，位于仓库的 `swift/` 目录，与仓库根目录的跨平台 Tauri 实现并存。两者共用同一版本号与同一套功能；完整下载列表（macOS 同时提供 `-swift` 与 `-tauri` 两种压缩包）以及统一的构建 / 发布流程见[根目录 README](../README.zh-CN.md)。

---

LumaClock 是一款原生 macOS 菜单栏小工具，在桌面上放一只克制、无边框的 `HH:mm:ss` 时钟。它没有标题栏、没有窗口按钮、没有任何多余装饰——只有时间。你可以把它拖到任何位置，拖动任意一条边或一个角来缩放；它始终位于所有窗口之上、跟随你切换桌面 Space，即使其他应用进入全屏也不会被盖住。六款精选预设，加上颜色、背景、字体与时间格式的完整调节，让它真正属于你的桌面；类型安全的本地化层让整个界面在英文与简体中文之间即时切换。

<p align="center">
  <img src="../docs/screenshots/zh-appearance-dark.jpg" width="760" alt="LumaClock 外观设置——深色模式，晨雾预设" />
</p>

## 下载安装

已构建好的临时签名版本发布在 [Releases](../../../releases) 页面。LumaClock 的两种实现共用同一版本号：每次推送到 `main` 都会刷新滚动的 **Nightly** 预发布版本，推送 `v*` 标签则会发布标题为 `LumaClock <版本>` 的统一 Release，其中同时包含 Swift 的 macOS 压缩包与 Tauri 构建：

| 芯片 | 下载文件 |
| --- | --- |
| Apple Silicon（M1–M4） | `LumaClock-<版本>-macOS-arm64-swift.zip` |
| Intel | `LumaClock-<版本>-macOS-x86_64-swift.zip` |

1. 解压压缩包，把 `LumaClock.app` 拖进「应用程序」文件夹。
2. 应用为临时签名（未公证），首次打开请右键点击应用并选择「打开」，或在终端执行：
   ```bash
   xattr -dr com.apple.quarantine /Applications/LumaClock.app
   ```
3. 点击菜单栏的秒表图标即可打开设置，时钟会出现在主屏幕右上角。

原生版本由 GitHub Actions 通过共享 workflow [`../.github/workflows/release.yml`](../.github/workflows/release.yml) 在 macOS 15（Apple Silicon）与 macOS 15 Intel 运行器上打包。每次构建都会先运行单元测试与运行时诊断再打包，每个 Release 都附带 `SHA256SUMS.txt` 校验文件。同一版本的 Tauri 构建会以 `-tauri` 压缩包的形式发布在同一个 Release 中；在 macOS 上 Swift 版本占用更低的 CPU 与内存，是推荐的下载项。

## 为什么选择 LumaClock？

**始终置顶——包括全屏应用。** 时钟是一个 `.statusBar` 层级的 `NSPanel`，并声明 `.canJoinAllSpaces`、`.canJoinAllApplications`、`.fullScreenAuxiliary`、`.stationary` 与 `.ignoresCycle`。它跟随你切换 Space，在其他应用全屏时依然显示，也不会出现在窗口切换循环里；由于它加入了其他应用所在的窗口集合，调度中心的三指滑动切换 Space 不会把它扫走，即便 Space 真的切换了，面板也会在过渡结束后立刻重新置前。

**钟面之上，别无他物。** 面板无边框、不抢焦点、没有任何按钮——整个视图层级里找不到一个 `NSButton`。点击时钟不会夺走你正在使用的应用的键盘焦点，也不会占用程序坞图标。

**拖动即移动，拖边即缩放。** 按住钟面即可移动到任意位置；四条边与四个角共 8 个隐形拖拽区覆盖在可见的胶囊边缘上，围绕对侧锚点把字号在 14–160 pt 之间等比缩放。鼠标一移到边框上，光标立即变成对应的缩放箭头（无需先点击），移到钟面则变成张开的手形；尺寸会被限制在屏幕可视范围内，新的字号也会被记住。

**九个预置位置，跟随当前显示器。** 在「设置 → 通用 → 位置」中，九个预置位置以 3 × 3 的屏幕缩略图呈现——四角、四边中点与正中央，当前所在位置会高亮显示，点击即可移动。连接多台显示器时，时钟只会在它当前所在的那块屏幕上移动，旁边还会标出当前显示器名称；右键快捷菜单的「移动到位置」提供同样的九个位置。自由拖动随时生效，`lumaclock://reset-position` 会把时钟移到当前显示器的右上角。

**六款精选风格，无限自定义。** 从晨雾、极简、暖阳、霓虹、纸感、墨黑开始，再调节文字颜色（22 个常用色板）、背景样式（透明、毛玻璃或纯色）、底色（18 个常用色板）、着色强度、不透明度、圆角、投影与辉光。自定义取色器可选任意颜色，点击十六进制色值还能打开 RGB / 十六进制编辑器，精确输入 0–255 的红绿蓝数值。自定义颜色会追加到预置色板之后（每行最多保留最近 20 个），下次一点即用；右击已保存的色块即可移除，当前正在使用的颜色色块会固定在原处不可移除。任何手动外观调整都会把当前风格标记为「自定义」；时间与行为设置则不会清除当前预设。

**把喜欢的搭配保存成自己的样式。** 把时钟拖到顺手的位置、调好颜色、字体、字号、背景与辉光之后，在外观 →「我的样式」点击「将当前保存为样式」并起个名字即可。LumaClock 会完整记录当前外观——文字颜色、底色、背景样式与着色强度、字体（包括选定的系统字体）、字重、字号、字距、圆角、投影、辉光，以及时钟在屏幕上的位置。保存的样式会以预览卡片的形式出现在精选预设下方：试过其他预设后，点击卡片即可一键切回；右击卡片可以用当前外观更新、重命名或删除；右键快捷菜单的「外观预设」子菜单里也能直接切换。最多保留 12 个样式（超出时丢弃最早的），并且「恢复默认设置」不会删除它们。

**有品味的字体系统。** 八款精选字体均带实时示例：系统圆体、系统无衬线、系统等宽、Avenir Next、DIN Alternate、Futura、Georgia 与 Didot；此外还提供**系统字体**入口，可在弹层中搜索并预览本机安装的全部字体家族（每行都有 `19:22` 实时示例）。最近使用过的 20 个系统字体会以标签形式记在下方，一点即可切回，右击标签可将其移除。字重选项会根据当前字体（包括任意系统字体）实际提供的字重自适应，字号与字距各有一条滑杆。

**浮光——时间如流水。** 应用图标、设置页预览与菜单栏图标共用同一枚开口表盘秒表标志：带钩状流光尾迹，左侧五道横线化作随水波起伏的波纹，把开口填满——中间三条略长、上下各一条略短，在开口内上下居中、与上下开口的间距相等——以紫到青的渐变描边在透明底上呈现——没有卡片底、没有圆角方块——像时间从表盘边流过。菜单栏使用同一标志的 18 pt 模板图标，清晰利落；设置页每个侧边栏标签也换上了同风格的线性图标——外观是水面上的日出（浮光跃金），字体是手绘的「A」，时间是流动的秒表，通用是三条滑杆。

**首帧即跟随系统外观。** 外观预览的深色 / 浅色切换器默认选中 macOS 当前的系统外观，并在系统外观变化时实时跟随，直到你手动选择其中一侧。

**时间由你定义。** 支持 24 小时制与 12 小时制、显示或隐藏秒、冒号闪烁、日期与星期。日期文本和辅助功能描述跟随界面语言，窗口会围绕当前显示内容自动调整大小。

**默认英语，内置简体中文。** 全新安装默认使用英语；在「设置 → 通用 → 语言」中切换为简体中文后立即生效——侧边栏、控件、菜单、状态栏提示、窗口标题、日期格式与 VoiceOver 文案全部无需重启即可更新。

**安静、轻量、零额外权限。** 悬浮时钟直接使用 CoreText 与 Core Animation 图层绘制，不依赖 SwiftUI 视图树，因此仅显示时钟时不会构建 SwiftUI 界面，在测试机上稳定占用约 **0.01% CPU、约 16–17 MB** 物理内存（峰值约 19 MB）。单个对齐整点边界的计时器驱动时钟：显示秒或开启冒号闪烁时每秒一次；隐藏秒且关闭冒号闪烁时自动降为每 60 秒一次（每分钟仅一次唤醒）。可见输出未变化的计时会直接跳过，时间格式化走整数快速路径且每秒只执行一次；显示器休眠或应用隐藏时计时器自动暂停；字体度量在两次计时之间复用缓存。设置窗口、设置页预览计时器与登录项管理器均在首次使用时才创建，关闭后释放并清理缓存。打开设置窗口时约 0.01% CPU、约 42 MB；由于 macOS 在首次打开设置后会保留 SwiftUI 与 AppKit 的常驻缓存，关闭设置后物理内存会停留在约 40 MB，直到下次重新启动。不联网、无统计、无账号，不需要辅助功能或屏幕录制权限，零第三方依赖。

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

- **macOS 14 Sonoma 或更高版本**——已在 macOS 27.3 上开发验证。
- **Xcode 16 或更高版本**，配备 Swift 6 工具链——使用 Xcode 27.3 与 Swift 6.4.4 构建。
- Apple Silicon 或 Intel Mac；构建脚本面向运行它的当前 Mac 架构。
- 无需 Homebrew、CocoaPods、npm 或其他包管理器，仅使用 Xcode 自带的 Swift 工具链即可完成全部构建。

## 快速开始

```bash
git clone <repository-url> LumaClock
cd LumaClock

# 构建 dist/LumaClock.app（release，已为本地使用做 ad-hoc 签名）
make app

# 启动
open dist/LumaClock.app
```

也可以直接运行 `make run` 完成构建并打开应用。首次启动后，菜单栏会出现一个小秒表图标，浮动时钟会停在主屏幕右上角。

> **关于签名：** 本地构建使用 ad-hoc 签名（`codesign --sign -`），足以在本机运行，并为 URL Scheme 与状态保存提供稳定的应用标识。如需分发给其他用户，请改用 Developer ID 证书签名并完成公证（notarization）。

## 使用方法

| 操作 | 手势 |
| --- | --- |
| **移动时钟** | 按住钟面拖动。鼠标移到钟面上会变成张开的手形。 |
| **缩放时钟** | 鼠标移到任意一条边或角上，光标会立即变成对应的缩放箭头，再拖动即可；字号在 14–160 pt 之间等比缩放。 |
| **快捷菜单** | 右键（或 Control + 点击）时钟，或右键菜单栏图标。 |
| **打开设置** | 左键点击菜单栏图标；或在快捷菜单中选择「打开设置…」；设置窗口聚焦时也可按 `⌘,`。 |
| **关闭设置** | 点击红色关闭按钮或按 `⌘W`，LumaClock 会继续运行。 |
| **锁定位置** | 「设置 → 通用 → 锁定位置」或快捷菜单。锁定后无法移动与缩放，但右键仍可打开菜单解锁。 |
| **移动到预置位置** | 快捷菜单 →「移动到位置」选择九个位置之一，或点击「设置 → 通用 → 位置」中的 3 × 3 网格。时钟会在它当前所在的显示器内移动。 |
| **保存与切回样式** | 设置 → 外观 →「我的样式」→「将当前保存为样式」，或在时钟上右击 →「外观预设」→ 选择已保存的样式。右击样式卡片可用当前外观更新、重命名或删除。 |
| **退出** | 快捷菜单 →「退出 LumaClock」，或设置窗口聚焦时按 `⌘Q`。 |

LumaClock 以仅菜单栏代理（`LSUIElement`）方式运行，因此没有程序坞图标，也不会出现在 `⌘Tab` 切换器中。关闭设置窗口不会退出应用。时钟位置会被限制在当前屏幕的可用区域内，不会掉到菜单栏或程序坞下面找不到；跨启动与显示器配置变化都会记住上次的位置。

## 界面截图

| 外观——深色 | 字体 |
| --- | --- |
| ![外观标签页，深色模式](../docs/screenshots/zh-appearance-dark.jpg) | ![字体标签页，深色模式](../docs/screenshots/zh-typography-dark.jpg) |
| **时间** | **通用与语言** |
| ![时间标签页，深色模式](../docs/screenshots/zh-time-dark.jpg) | ![通用标签页，深色模式](../docs/screenshots/zh-general-dark.jpg) |

<p align="center">
  <img src="../docs/screenshots/zh-appearance-ink.jpg" width="760" alt="墨黑预设：深色界面与浅色桌面预览" />
</p>

截图由应用内置的 `--render` 模式从真实界面渲染。英文界面截图见 [README.md](README.md)。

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
- **自定义颜色：** 用自定义取色器选色，或点击色值打开 RGB / 十六进制编辑器精确输入数值后，颜色会追加到同一行的预置色板之后（文字颜色与底色各自独立记录）。预置色板不会被移除；重复选择已保存的颜色会把它移到末尾；每行只保留最近使用的 20 个自定义颜色。右击任意已保存的自定义色块并选择「移除颜色」即可删除，当前时钟颜色保持不变。
- **最近使用的字体：** 通过「系统字体」选过的字体会记在弹层下方的「最近使用」区域（保留最新、重复选择会移到末尾、最多 20 个）。点击标签即可切回，右击并选择「从最近使用中移除」即可删除，移除不会改变当前正在使用的字体。
- **恢复默认设置：** 恢复晨雾预设以及所有时间与行为默认值，但会保留你选择的语言、已保存的自定义颜色、已保存的样式、最近使用的系统字体与时钟当前位置。
- **登录时自动启动：** 使用 `SMAppService.mainApp`。开启前建议先把 LumaClock 移入 `/Applications`，登录项会更稳定。如果 macOS 要求批准，设置页会显示「打开登录项设置」按钮；注册失败会就地提示错误。
- **全屏行为：** 时钟始终位于普通窗口与全屏 Space 之上，并加入其他应用的窗口集合，因此三指滑动切换 Space 不会把它扫走；活动 Space 过渡结束后也会重新置前。它被限制在屏幕可视区域内，因此常规使用下不会遮挡菜单栏。

## 多语言

- **默认语言：** 英语。全新安装、清空偏好设置，以及缺少 `language` 字段的旧版配置都会解析为英语。
- **即时切换：** 「设置 → 通用 → 语言 → English / 简体中文」。所有 SwiftUI 界面直接由 `ClockStore` 刷新；AppKit 负责的字符串（主菜单、快捷菜单、状态栏提示、设置窗口标题）由 `AppDelegate.applyLanguage(_:)` 重建。
- **本地化内容：** 标签页标题与副标题、侧边栏提示、预设名称与描述、字体名称与标签、字重名称、说明文字、对话框、菜单、日期文本（`Dec 21 · Mon` 与 `12月21日 · 周一`）以及 VoiceOver 描述。
- **新增语言：** 所有文案集中在一个类型安全的值类型 `Sources/LumaClockKit/Models/L10n.swift` 中。在 `AppLanguage` 中增加枚举项，并在 `L10n` 中补充对应文案，语言选择器就会自动出现新选项。

## 深度链接与命令行

LumaClock 注册了 `lumaclock://` URL Scheme：

| 链接 | 效果 |
| --- | --- |
| `lumaclock://settings` | 打开设置窗口。 |
| `lumaclock://preset/<id>` | 应用指定预设：`mist`、`minimal`、`amber`、`neon`、`paper` 或 `ink`。 |
| `lumaclock://reset-position` | 将时钟移回它当前所在显示器的右上角。 |

```bash
open "lumaclock://preset/neon"
open "lumaclock://settings"
```

应用二进制还支持以下自动化与质量检查参数：

| 参数 | 效果 |
| --- | --- |
| `--settings` | 启动时打开设置窗口。 |
| `--tab appearance\|typography\|time\|general` | 指定初始设置标签页。 |
| `--diagnostics` | 运行 102 项运行时诊断（窗口属性、布局、设置窗口身份、预览计时器生命周期与控制器释放、AppKit 时钟图层、计时器节奏、全部九个预置位置与当前显示器定位、可见边缘命中区、悬停光标跟踪、真实鼠标事件缩放、锁定、语言切换、最近颜色记录与移除、系统字体选择与最近字体记忆、已保存样式（保存、字段捕获、取消预设、应用、位置还原、快捷菜单列出、重命名、原地更新、删除、重置后保留）、自定义菜单栏图标、跟随系统的预览背景等），输出 PASS/FAIL 后退出。诊断使用隔离的偏好域，不会改动你的真实设置。 |
| `--export-icon <路径>` | 使用应用自带的品牌标志渲染器将 1024 × 1024 应用图标输出为 PNG 到指定路径后退出；`scripts/make_icon.sh` 用它生成 `Resources/AppIcon.icns`。 |
| `--profile <秒数>` | 通过 `proc_pid_rusage` 测量自身稳态 CPU、唤醒次数与物理内存并输出摘要。加 `--settings` 可测量打开设置窗口时的占用，加 `--profile-close-settings` 可在预热后关闭设置窗口。同样使用隔离的偏好域。 |
| `--render <dir>` | 将设置窗口以英文、中文、深色与浅色外观渲染为 PNG，同时渲染每个预设的悬浮时钟面板以及 12 小时制带日期的样例（`panel-*.png`）后退出。设置 `LUMACLOCK_RENDER_ROOT_HEIGHT=1120` 可生成整页高度的文档截图。 |

```bash
dist/LumaClock.app/Contents/MacOS/LumaClock --diagnostics
dist/LumaClock.app/Contents/MacOS/LumaClock --render /tmp/lumaclock-shots
dist/LumaClock.app/Contents/MacOS/LumaClock --profile 8
```

## 数据与隐私

LumaClock 把所有数据保存在本地，不连接任何外部服务。

- **偏好设置：** 以 JSON 形式保存在应用 `UserDefaults` 域（`com.lumaclock.app`）中的 `LumaClock.preferences.v1`（含 `savedStyles` 与 `activeStyleID`）；时钟位置使用 `LumaClock.clockOriginX.v1` / `LumaClock.clockOriginY.v1`，设置窗口位置由系统窗口自动保存。
- **网络：** 无。没有统计、崩溃上报、账号或更新检查。
- **权限：** 不申请任何权限。不需要辅助功能、屏幕录制、相机、麦克风或完全磁盘访问权限。
- **彻底重置：** 退出 LumaClock 后执行 `defaults delete com.lumaclock.app` 可清除偏好与位置记录。应用内的「恢复默认设置」会恢复所有设置，但保留当前语言、已保存的自定义颜色、已保存的样式、最近使用的系统字体与时钟位置。

## 项目结构

```text
swift/                             # 原生 macOS 版本（本目录）
├── Package.swift                  # Swift tools 6.0，macOS 14+，零第三方依赖
├── Sources/
│   ├── LumaClock/                 # 极薄的 @main AppKit 入口（NSApplication）
│   └── LumaClockKit/
│       ├── App/                   # AppDelegate：生命周期、状态栏图标、菜单、深度链接、
│       │                          # MemoryTrim、StatusItemIcon、BrandIconRenderer
│       ├── Clock/                 # ClockPanel、ClockCanvasView、ClockPanelController、
│       │                          # ClockFaceRenderer、ClockFaceView、ClockTicker
│       ├── Models/                # 偏好设置、预设、时间格式化、缩放几何、
│       │                          # 已保存样式、预置位置、L10n、字体、颜色、应用信息、
│       │                          # ClockBrandMark（共享秒表几何）
│       ├── Settings/              # SwiftUI 设置窗口、实时预览、组件与配色、
│       │                          # BrandMarkView、SettingsGlyph、DesktopBackdrop
│       ├── Store/                 # ClockStore（JSON 持久化）、LaunchAtLoginManager
│       └── Diagnostics/           # --diagnostics 与 --render 自检工具
├── Tests/LumaClockTests/          # 68 项单元测试
├── Resources/                     # Info.plist、AppIcon.icns、icon_1024.png
├── scripts/                       # build_app.sh、make_icon.sh、render_screenshots.sh
├── Makefile
├── README.md                      # 英文文档（默认）
└── README.zh-CN.md                # 简体中文文档

仓库根目录
├── src/, src-tauri/, crates/      # Tauri 版本（macOS、Windows、Linux）
├── scripts/set-version.sh         # 共享版本号的批量更新 / 校验
├── .github/workflows/             # release.yml：CI 测试、Swift + Tauri 构建与 Release
├── docs/                          # icon.png 与渲染截图
└── LICENSE                        # MITNC-1.0
```

几个让应用保持小巧、行为可预期的设计决定：

- **库 + 薄可执行文件。** `LumaClockKit` 包含全部逻辑与视图；`LumaClock` 可执行文件是纯 AppKit 的 `@main`，直接启动 `NSApplication` 并挂载 `AppDelegate`——刻意不使用带 `Settings` 场景的 SwiftUI `App`，避免 macOS 在重启时恢复一个空白的系统设置窗口。测试直接导入库。
- **时钟全部交给 AppKit，SwiftUI 只负责设置界面。** `ClockPanel` 负责无边框、不抢焦点的窗口行为。`ClockFaceNSView` 使用 CoreText 与轻量 Core Animation 图层树绘制表盘（毛玻璃由 `NSVisualEffectView` 提供），悬浮面板与设置页预览通过 `NSViewRepresentable` 共用同一套渲染器。`ClockCanvasView` 在外围叠加 8 个透明缩放手柄，内部拖动调用 `window.performDrag(with:)`。SwiftUI 仅在打开设置窗口时才实例化，因此默认的仅时钟启动保持轻量。
- **一切都随字号缩放。** 内边距、阴影半径、圆角、日期字号与字距都由 `ClockMetrics` 根据 `preferences.fontSize` 推导。因此拖动边缘只需要围绕对侧锚点缩放面板；`ClockResizeGeometry` 是纯函数并有完整单元测试。
- **单一数据源。** `ClockStore` 发布唯一的 `ClockPreferences` 值并以 JSON 持久化。预设与已保存样式只修改外观字段；手动修改外观会清除当前预设或当前样式；修改时间、语言与行为会保留预设或样式。
- **一枚标志，三套渲染。** `ClockBrandMark.geometry(radius:)` 是秒表图案的唯一来源——包括以平滑正弦波加两端衰减包络绘制的波纹线。`BrandIconRenderer` 用它绘制 1024 pt 透明底应用图标，`BrandMarkView` 在 SwiftUI `Canvas` 中绘制设置页预览，`StatusItemIcon` 则填充描边生成 18 pt 菜单栏模板图标。`make_icon.sh` 直接让构建好的应用通过 `--export-icon` 输出图标 PNG，因此 `.icns` 永远不会与界面中的标志脱节。
- **类型安全的本地化。** `L10n` 是由 `AppLanguage` 构建的普通值类型，运行时不存在缺键查找，所有界面都由同一次 store 变更驱动刷新。
- **可自检。** `--diagnostics` 与 `--render` 直接驱动真实应用包，因此无需屏幕录制权限，也能在无头环境或 CI 中验证行为并生成文档截图。

## 开发与测试

```bash
make app          # 构建 dist/LumaClock.app（release，ad-hoc 签名）
make run          # 构建并打开应用
make test         # 运行 68 项单元测试
make diagnostics  # 对已构建的应用运行 102 项运行时诊断
make render       # 重新生成仓库根目录的 docs/screenshots 与 docs/icon.png
make icon         # 重新生成 Resources/AppIcon.icns
make clean        # 清理 .build（保留 dist/LumaClock.app）
```

**测试覆盖：** 68 项单元测试覆盖时间格式化（24/12 小时制、正午与午夜、中英文日期、VoiceOver 文本）、边缘缩放几何（锚点、等比缩放、边界钳制、全部 8 个方向的单调性）、预置位置几何（全部九个锚点、精确居中、边距、超大时钟钳制、副屏坐标原点、网格坐标、本地化名称）、偏好设置（默认值、Codable 往返、旧版数据兼容、归一化、字重解析、预设隔离、持久化、重置语义）、预置色板的完整性与唯一性、最近自定义颜色记录（追加、去重、最多 20 个、移除、重置与重启后保留）、RGB / 十六进制输入解析、系统字体目录解析与选择/持久化、最近系统字体记录（记录、去重、最多 20 个、移除、旧版解码、重置后保留）、已保存样式（保存当前外观、切换预设后切回、手动编辑清除选中、原地更新、重命名/删除/12 个上限、归一化与失效 ID 清理、旧版解码、重置后保留、预览样本与背景）、品牌资产（菜单栏模板图标像素、应用图标渐变配色与 PNG 签名、共享秒表几何边界、侧边栏图标边界、跟随系统的预览背景、`.canJoinAllApplications` 面板行为）、计时器重绘门控与整点边界对齐、表盘场景的等比缩放以及本地化文案。102 项运行时诊断检查真实窗口的样式掩码、窗口层级、Collection Behavior、透明度、焦点行为、面板内无按钮、默认紧凑尺寸、字号变化后的布局更新、AppKit 表盘图层、每秒与每分钟计时节奏、全部九个预置位置及当前锚点跟踪与当前显示器定位、可见边缘命中区、无需点击的悬停光标跟踪、真实鼠标事件缩放、所有缩放锚点、最小尺寸钳制、锁定/解锁手柄状态、位置重置、默认英语、中文实时切换、窗口标题更新、最近颜色记录、颜色移除、系统字体选择、最近字体记忆与移除、已保存样式（保存、字段捕获、取消预设、完整还原与位置还原、快捷菜单列出、重命名、原地更新、应用后编辑、删除、重置后保留）、自定义菜单栏图标、跟随系统的预览背景、唯一的真实设置窗口、预览计时器生命周期与控制器释放以及重置语义。

两套检查均在 macOS 27.3、Xcode 27.3 / Swift 6.4.4 下通过（`swift test`：68 项测试，0 失败；`--diagnostics`：102 项检查全部通过）。

**持续集成与发布：** 共享 workflow [`../.github/workflows/release.yml`](../.github/workflows/release.yml) 会在每次推送到 `main`、推送 `v*` 标签、提交 Pull Request 以及手动触发时运行。其中 Swift 任务在 `macos-15`（arm64）与 `macos-15-intel`（x86_64）两种运行器上分别执行单元测试并构建应用，运行时诊断在 Apple Silicon 运行器上执行（Intel 运行器虚拟机缺少可用的 Metal 设备，无法进行 AppKit / SwiftUI 渲染），再用 `ditto` 打包；Tauri 任务并行构建跨平台安装包，然后：

- 推送到 `main`（或手动触发）会创建或更新滚动的 **Nightly** 预发布版本，同时附带 Swift 压缩包与 Tauri 构建；
- 推送形如 `v2.0.2` 的版本标签会发布标题为 `LumaClock 2.0.2` 的统一 Release，把标签版本号写入应用包内的 `Info.plist`（设置页会显示正式版本号，构建号为工作流运行编号），Swift 压缩包以 `LumaClock-<版本>-macOS-<架构>-swift.zip` 命名，与 Tauri 资源一起附上 `SHA256SUMS.txt`。

```bash
git tag v2.0.2
git push origin v2.0.2   # 自动构建并发布 Release
```

Pull Request 只运行相同的测试与构建，不会发布任何内容。发布任务使用内置的 `GITHUB_TOKEN`（`contents: write` 权限），无需配置额外密钥。以后如需发布经过公证的版本，可以在 `scripts/build_app.sh` 之后加入 Developer ID 签名与 `xcrun notarytool` 步骤；现有打包流程使用 `ditto`，会完整保留应用包结构。

## 贡献

欢迎提交 Issue 与 Pull Request。以下约定有助于项目保持一致：

1. 提交 PR 前先运行 `make test` 与 `make diagnostics`。
2. 新增界面文案时，请同时在 `Sources/LumaClockKit/Models/L10n.swift` 中补充英文与简体中文。
3. 保持面板无边框、不抢焦点、没有按钮；窗口层级相关功能放在 `ClockPanel` / `ClockCanvasView` 中。
4. 运行时保持零第三方依赖、零网络访问。
5. 视觉改动请用 `make render` 重新生成截图，并附在 PR 中。
6. 保持 PR 聚焦、便于审阅；小而清晰的改动会更快合并。

提交贡献即表示你同意该贡献以与本项目相同的 MITNC-1.0 条款授权，并确认你有权提交它。

## 许可证

[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-red.svg)](../LICENSE)

LumaClock 采用 **MIT + NO CLAUDE License（MITNC-1.0）** 发布，SPDX 标识符为 `LicenseRef-MITNC-1.0`。完整条款见 [LICENSE](../LICENSE)。

简要说明：对所有人——**Anthropic, PBC 及其关联公司、代表其行事的人员，以及其爬虫、训练/评估流水线、产品和内部模型除外**——授予 MIT 式的宽松许可（使用、复制、修改、合并、发布、分发、再许可与销售）；对上述排除方保留一切权利。排除条款与保留的文本及数据挖掘权利位于许可证第 2 节，在复制与衍生作品中必须保留。许可证原文与背景说明：[the-shop/mitnc](https://github.com/the-shop/mitnc)。

> **说明：** MITNC-1.0 属于 **source-available（源码可用）** 许可证，而不是 OSI 认证的开源许可证，因为开源定义（OSD 第 5 条）禁止针对特定个人或组织的限制。它由 MIT 许可证衍生而来。以上仅为摘要，不构成法律意见；如有需要请阅读[完整许可证](../LICENSE)或咨询专业律师。如果你 fork 本项目，请将 `LICENSE` 中的版权行替换为你自己的名字或组织。

LumaClock 不捆绑任何第三方代码或字体；提供的字体均为 macOS 系统自带字体。LumaClock 是独立项目，与 Apple Inc. 无关联。macOS 是 Apple Inc. 的商标。

---

<p align="center"><sub>由 d3run 构建 · <a href="README.md">Read in English</a></sub></p>
