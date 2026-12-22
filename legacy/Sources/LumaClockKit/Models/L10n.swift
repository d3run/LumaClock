import Foundation

/// The two interface languages. English is the default for fresh installs.
public enum AppLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case english = "en"
    case simplifiedChinese = "zh-Hans"

    public var id: String { rawValue }

    /// Endonym shown in the language picker, never translated.
    public var displayName: String {
        switch self {
        case .english: return "English"
        case .simplifiedChinese: return "简体中文"
        }
    }
}

/// Typed, runtime-switchable copy for the whole app. English is the base language and
/// Simplified Chinese is provided alongside it. Keeping copy in one value type means a
/// language change updates every open surface immediately, without relaunching.
public struct L10n: Sendable {
    public let language: AppLanguage

    public init(_ language: AppLanguage) {
        self.language = language
    }

    private func t(_ en: String, _ zh: String) -> String {
        language == .english ? en : zh
    }

    // MARK: - Brand & shared chrome

    public var brandTagline: String { t("Desktop Clock", "浮光时钟") }
    public var settingsWindowTitle: String { t("LumaClock Settings", "LumaClock 设置") }
    public var statusItemTooltip: String {
        t("LumaClock · Click to open Settings, right-click for quick menu",
          "LumaClock · 点击打开设置，右键打开快捷菜单")
    }

    public var desktopControls: String { t("Desktop controls", "桌面操作") }
    public var hintMove: String { t("Drag to move the clock", "按住钟面拖动位置") }
    public var hintResize: String { t("Drag edges to resize", "拖动四边或四角缩放") }
    public var hintMenu: String { t("Right-click for menu", "右键打开快捷菜单") }
    public var statusRunning: String { t("Desktop clock is running", "桌面时钟运行中") }
    public func versionLabel(_ version: String) -> String {
        t("Version \(version)", "版本 \(version)")
    }
    public var macOSLabel: String { "macOS" }

    // MARK: - Tabs

    public var tabAppearance: String { t("Appearance", "外观") }
    public var tabTypography: String { t("Typography", "字体") }
    public var tabTime: String { t("Time", "时间") }
    public var tabGeneral: String { t("General", "通用") }

    public var subtitleAppearance: String {
        t("Pick a curated look, or tune every color and texture yourself.",
          "选择一种风格，或调出只属于你的颜色与质感。")
    }
    public var subtitleTypography: String {
        t("Type gives time its character. Choose a family, weight, size and spacing.",
          "字体会改变时间的气质。挑选字体、字重、大小与字距。")
    }
    public var subtitleTime: String {
        t("Decide how time is shown: hour system, seconds, date and colon.",
          "决定时间如何显示：时制、秒、日期与冒号。")
    }
    public var subtitleGeneral: String {
        t("Language, window behavior, launch at login and app information.",
          "语言、窗口行为、开机启动与应用信息。")
    }

    // MARK: - Live preview

    public var livePreview: String { t("Live preview", "实时预览") }
    public var dark: String { t("Dark", "深色") }
    public var light: String { t("Light", "浅色") }
    public func previewAccessibility(_ name: String) -> String {
        t("\(name) desktop preview", "\(name)桌面预览")
    }

    // MARK: - Appearance

    public var stylePresets: String { t("Style Presets", "风格预设") }
    public var custom: String { t("Custom", "自定义") }
    public var textColor: String { t("Text Color", "文字颜色") }
    public var customColor: String { t("Custom", "自定义") }
    public var editRGB: String { t("Edit RGB / Hex", "编辑 RGB / 十六进制") }
    public var done: String { t("Done", "完成") }
    public var removeColor: String { t("Remove Color", "移除颜色") }
    public var rgbHint: String {
        t("Enter red, green and blue (0–255) or a hex value.", "输入红、绿、蓝数值（0–255）或十六进制色值。")
    }
    public var background: String { t("Background", "背景") }
    public var transparent: String { t("Transparent", "透明") }
    public var glass: String { t("Glass", "毛玻璃") }
    public var solid: String { t("Solid", "纯色") }
    public var transparentHint: String {
        t("The clock floats directly over your desktop and windows, keeping only type and light.",
          "时钟直接浮在桌面与窗口之上，只保留文字与光影。")
    }
    public var fill: String { t("Fill", "底色") }
    public var tintStrength: String { t("Tint strength", "着色强度") }
    public var opacity: String { t("Opacity", "不透明度") }
    public var cornerRadius: String { t("Corner radius", "圆角") }
    public var lightAndShadow: String { t("Shadows & Glow", "光影") }
    public var dropShadow: String { t("Drop shadow", "投影") }
    public var glow: String { t("Glow", "辉光") }
    public var lightHint: String {
        t("Drop shadow adds depth; glow blooms in the text color — ideal for dark desktops and neon looks.",
          "投影增加层次感；辉光使用文字颜色向外晕染，适合深色桌面与霓虹风格。")
    }
    public var myStyles: String { t("My Styles", "我的样式") }
    public var saveCurrentStyle: String { t("Save Current as Style", "将当前保存为样式") }
    public var savedStylesHint: String {
        t("Save the current colors, font, size and clock position as your own style, then switch back to it anytime.",
          "把当前的颜色、字体、字号与时钟位置保存成自己的样式，之后随时一键切换回来。")
    }
    public var savedStylesManageHint: String {
        t("Click to apply · right-click to update, rename or delete", "点击应用 · 右击可更新、重命名或删除")
    }
    public var updateStyle: String { t("Update with Current Look", "用当前外观更新") }
    public var renameStyle: String { t("Rename…", "重命名…") }
    public var deleteStyle: String { t("Delete Style", "删除样式") }
    public var renameStyleTitle: String { t("Rename Style", "重命名样式") }
    public var styleNamePlaceholder: String { t("Style name", "样式名称") }
    public var styleEditorHint: String {
        t("Saves the current colors, typeface, size, background and clock position.",
          "会保存当前的颜色、字体、字号、背景与时钟位置。")
    }
    public var save: String { t("Save", "保存") }
    public func defaultStyleName(_ index: Int) -> String {
        t("My Style \(index)", "我的样式 \(index)")
    }

    public func presetName(_ id: String) -> String {
        switch id {
        case "mist": return t("Mist", "晨雾")
        case "minimal": return t("Minimal", "极简")
        case "amber": return t("Amber", "暖阳")
        case "neon": return t("Neon", "霓虹")
        case "paper": return t("Paper", "纸感")
        case "ink": return t("Ink", "墨黑")
        default: return id.capitalized
        }
    }

    public func presetBlurb(_ id: String) -> String {
        switch id {
        case "mist": return t("Soft glass", "柔和毛玻璃")
        case "minimal": return t("Pure white", "纯白无底")
        case "amber": return t("Warm glow", "琥珀微光")
        case "neon": return t("Mint neon", "薄荷荧光")
        case "paper": return t("Dark card", "深色卡片")
        case "ink": return t("For light desktops", "浅色桌面")
        default: return ""
        }
    }

    // MARK: - Typography

    public var typeface: String { t("Typeface", "字体") }
    public var weight: String { t("Weight", "字重") }
    public var sizeAndTracking: String { t("Size & Tracking", "字号与字距") }
    public var fontSize: String { t("Size", "字号") }
    public var tracking: String { t("Tracking", "字距") }
    public var typographyTip: String {
        t("Tip: you can also drag any edge or corner of the clock on the desktop to resize it freely.",
          "小技巧：在桌面上直接拖动时钟的四边或四角，也可以无级缩放大小。")
    }
    public var boldBadge: String { "BOLD" }

    public func dinSingleWeightNote(_ familyName: String) -> String {
        t("\(familyName) only ships with a Bold weight, so it is selected automatically.",
          "\(familyName) 只提供粗体字重，已自动匹配。")
    }

    public func singleWeightNote(_ familyName: String) -> String {
        t("\(familyName) only ships with one weight, so it is selected automatically.",
          "\(familyName) 只提供单一字重，已自动选中。")
    }

    public var systemFontTitle: String { t("System Font", "系统字体") }
    public var systemFontSubtitle: String {
        t("Choose from every font installed on this Mac", "从本机安装的所有字体中选择")
    }
    public var systemFontSelected: String {
        t("Installed on this Mac", "本机已安装字体")
    }
    public var systemFontBadge: String { t("System", "系统") }
    public var recentFonts: String { t("Recently Used", "最近使用") }
    public var recentFontsHint: String {
        t("Click to switch back · right-click to remove", "点击切换回来 · 右击可移除")
    }
    public var removeRecentFont: String { t("Remove from Recently Used", "从最近使用中移除") }
    public var chooseFont: String { t("Choose…", "选择…") }
    public var changeFont: String { t("Change…", "更换…") }
    public var searchFonts: String { t("Search fonts", "搜索字体") }
    public var fontPickerTitle: String { t("System Fonts", "系统字体") }
    public func fontCount(_ count: Int) -> String {
        t("\(count) font families", "\(count) 个字体家族")
    }
    public func noMatchingFonts(_ query: String) -> String {
        t("No fonts match “\(query)”", "没有匹配“\(query)”的字体")
    }

    public func partialWeightsNote(_ familyName: String) -> String {
        t("\(familyName) only includes some weights; other choices are matched to the closest style.",
          "\(familyName) 仅提供部分字重，其余会自动匹配最接近的样式。")
    }

    public func fontFamilyName(_ family: ClockFontFamily) -> String {
        switch family {
        case .rounded: return t("System Rounded", "系统圆体")
        case .system: return t("System Sans", "系统无衬线")
        case .mono: return t("System Mono", "系统等宽")
        case .avenirNext: return "Avenir Next"
        case .dinAlternate: return "DIN Alternate"
        case .futura: return "Futura"
        case .georgia: return "Georgia"
        case .didot: return "Didot"
        }
    }

    public func fontFamilyTagline(_ family: ClockFontFamily) -> String {
        switch family {
        case .rounded: return t("Soft · Modern", "柔和 · 现代")
        case .system: return t("Clean · Neutral", "干净 · 中性")
        case .mono: return t("Tabular · Geeky", "等宽 · 极客")
        case .avenirNext: return t("Geometric · Elegant", "几何 · 优雅")
        case .dinAlternate: return t("Instrument · Crisp", "仪表 · 硬朗")
        case .futura: return t("Retro · Futuristic", "复古 · 未来")
        case .georgia: return t("Serif · Bookish", "衬线 · 书卷")
        case .didot: return t("Contrast · Editorial", "高对比 · 时装")
        }
    }

    public func fontWeightName(_ weight: ClockFontWeight) -> String {
        switch weight {
        case .light: return t("Light", "细体")
        case .regular: return t("Regular", "常规")
        case .medium: return t("Medium", "中等")
        case .semibold: return t("Semibold", "半粗")
        case .bold: return t("Bold", "粗体")
        }
    }

    public func pointValue(_ value: Double) -> String {
        "\(Int(value.rounded())) pt"
    }

    public func trackingValue(_ value: Double) -> String {
        String(format: "%+.1f pt", value)
    }

    public func percentValue(_ fraction: Double) -> String {
        "\(Int((fraction * 100).rounded()))%"
    }

    // MARK: - Time

    public var timeFormat: String { t("Time Format", "时间格式") }
    public var format24: String { t("24-hour", "24 小时制") }
    public var format12: String { t("12-hour", "12 小时制") }
    public var format24Description: String {
        t("For example 19:22:27 — compact and direct, ideal for most desktops and work setups.",
          "例如 19:22:27，紧凑直观，适合大多数桌面与工作场景。")
    }
    public var format12Description: String {
        t("For example 7:22:27 PM — noon and midnight correctly show as 12, with an AM / PM marker.",
          "例如 7:22:27 PM，正午与午夜会正确显示为 12，并附带 AM / PM 标记。")
    }
    public var whatToShow: String { t("What to Show", "显示内容") }
    public var showSeconds: String { t("Show seconds", "显示秒") }
    public var showSecondsSubtitle: String {
        t("When off, only hours and minutes are shown and the clock gets narrower.",
          "关闭后仅显示 时:分，时钟会自动收窄。")
    }
    public var blinkColon: String { t("Blink colon", "冒号闪烁") }
    public var blinkColonSubtitle: String {
        t("The colon fades in and out every second for a subtle sense of rhythm.",
          "冒号每秒明暗交替，让时间更有呼吸感。")
    }
    public var showDate: String { t("Show date", "显示日期") }
    public var showDateSubtitle: String {
        t("Shows month and day beneath the time; the size scales with the clock.",
          "在时间下方显示「月日」，字号会随主字号自动缩放。")
    }
    public var showWeekday: String { t("Show weekday", "显示星期") }
    public var showWeekdaySubtitle: String {
        t("Only applies when the date is shown, e.g. “Dec 21 · Mon”.",
          "仅在显示日期时生效，例如「12月21日 · 周一」。")
    }

    // MARK: - General

    public var languageSection: String { t("Language", "语言") }
    public var languageSubtitle: String {
        t("Interface language. Changes take effect immediately.",
          "界面语言，切换后立即生效。")
    }
    public var windowSection: String { t("Window", "窗口") }
    public var lockPosition: String { t("Lock position", "锁定位置") }
    public var lockPositionSubtitle: String {
        t("Disables moving and edge/corner resizing to prevent accidental changes. Right-click the clock to unlock it from the menu.",
          "开启后无法拖动，也禁用四边与四角的缩放，避免误触；右键时钟仍可打开菜单解锁。")
    }
    public var position: String { t("Position", "位置") }
    public var positionSubtitle: String {
        t("Move the clock to a preset spot on the display it is currently on. You can still drag it anywhere.",
          "将时钟移动到它当前所在显示器的预设位置；仍可随时自由拖动。")
    }
    public func positionCurrentDisplay(_ name: String) -> String {
        t("Current display: \(name)", "当前显示器：\(name)")
    }
    /// Short name of one of the nine preset spots, e.g. "Top-Left" / "左上".
    public func positionName(_ anchor: ClockScreenAnchor) -> String {
        switch anchor {
        case .topLeft: return t("Top-Left", "左上")
        case .topCenter: return t("Top-Center", "中上")
        case .topRight: return t("Top-Right", "右上")
        case .middleLeft: return t("Middle-Left", "左中")
        case .center: return t("Center", "中间")
        case .middleRight: return t("Middle-Right", "右中")
        case .bottomLeft: return t("Bottom-Left", "左下")
        case .bottomCenter: return t("Bottom-Center", "中下")
        case .bottomRight: return t("Bottom-Right", "右下")
        }
    }
    /// Action label / tooltip for a preset position button or menu item.
    public func moveToPosition(_ anchor: ClockScreenAnchor) -> String {
        t("Move to \(positionName(anchor))", "移动到\(positionName(anchor))")
    }

    public var launchSection: String { t("Launch", "启动") }
    public var launchAtLogin: String { t("Launch at login", "登录时自动启动") }
    public var launchAtLoginSubtitle: String {
        t("Show LumaClock automatically after you log in to your Mac.",
          "登录 Mac 后自动在桌面显示 LumaClock。")
    }
    public var launchTip: String {
        t("Tip: move LumaClock into your Applications folder before enabling launch at login for a more reliable login item.",
          "提示：将 LumaClock 放入「应用程序」文件夹后再开启开机启动，登录项会更稳定。")
    }
    public var launchNeedsApproval: String {
        t("Allow LumaClock in System Settings › General › Login Items.",
          "需要在「系统设置 › 通用 › 登录项」中允许 LumaClock。")
    }
    public var openLoginItemsSettings: String { t("Open Login Items Settings", "打开登录项设置") }
    public func launchError(_ detail: String) -> String {
        t("Couldn’t change launch at login: \(detail)", "无法修改开机启动：\(detail)")
    }

    public var aboutDescription: String {
        t("A quiet little clock for your desktop. Borderless and button-free, always on top across full-screen apps, and resizable from every edge.",
          "一只安静停在桌面上的小时钟。无边框、无按钮，跨全屏置顶，四边可缩放。")
    }
    public var resetToDefaults: String { t("Reset to Defaults", "恢复默认设置") }
    public var quitApp: String { t("Quit LumaClock", "退出 LumaClock") }
    public var resetAlertTitle: String { t("Reset to default settings?", "恢复默认设置？") }
    public var resetAlertMessage: String {
        t("Appearance, typography, time format, opacity and position lock will return to their original values. The clock stays where it is, and your language choice, saved custom colors and saved styles are kept.",
          "外观、字体、时间格式、透明度与锁定状态都会恢复为初始值，时钟位置保持不变，语言选择、已保存的自定义颜色与已保存的样式也会保留。")
    }
    public var cancel: String { t("Cancel", "取消") }
    public var reset: String { t("Reset", "恢复默认") }

    // MARK: - Menus

    public var menuOpenSettings: String { t("Open Settings…", "打开设置…") }
    public var menuSettings: String { t("Settings…", "设置…") }
    public var menuAppearancePresets: String { t("Appearance Presets", "外观预设") }
    public var menuShowSeconds: String { t("Show Seconds", "显示秒") }
    public var menuBlinkColon: String { t("Blink Colon", "冒号闪烁") }
    public var menuShowDate: String { t("Show Date", "显示日期") }
    public var menuLockPosition: String { t("Lock Position", "锁定位置") }
    public var menuMoveToPosition: String { t("Move to Position", "移动到位置") }
    public var menuQuit: String { t("Quit LumaClock", "退出 LumaClock") }
    public var menuAbout: String { t("About LumaClock", "关于 LumaClock") }
    public var menuHide: String { t("Hide LumaClock", "隐藏 LumaClock") }
    public var menuHideOthers: String { t("Hide Others", "隐藏其他") }
    public var menuShowAll: String { t("Show All", "全部显示") }
    public var menuWindow: String { t("Window", "窗口") }
    public var menuCloseWindow: String { t("Close Window", "关闭窗口") }
    public var menuMinimize: String { t("Minimize", "最小化") }
}
