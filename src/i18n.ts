import type { AppLanguage, ClockFontFamily, ClockFontWeight, ClockScreenAnchor } from "./types";

export function platformLabel(platform: string): string {
  switch (platform) {
    case "macos":
      return "macOS";
    case "windows":
      return "Windows";
    case "linux":
      return "Linux";
    default:
      return platform;
  }
}

export function createL10n(language: AppLanguage, platform: string) {
  const zh = language === "zh-Hans";
  const t = (en: string, cn: string) => (zh ? cn : en);
  const positionName = (anchor: ClockScreenAnchor) => {
    switch (anchor) {
      case "topLeft":
        return t("Top-Left", "左上");
      case "topCenter":
        return t("Top-Center", "中上");
      case "topRight":
        return t("Top-Right", "右上");
      case "middleLeft":
        return t("Middle-Left", "左中");
      case "center":
        return t("Center", "中间");
      case "middleRight":
        return t("Middle-Right", "右中");
      case "bottomLeft":
        return t("Bottom-Left", "左下");
      case "bottomCenter":
        return t("Bottom-Center", "中下");
      case "bottomRight":
        return t("Bottom-Right", "右下");
    }
  };

  return {
    language,
    platform,
    // Brand & shared chrome
    brandTagline: t("Desktop Clock", "浮光时钟"),
    settingsWindowTitle: t("LumaClock Settings", "LumaClock 设置"),
    desktopControls: t("Desktop controls", "桌面操作"),
    hintMove: t("Drag to move the clock", "按住钟面拖动位置"),
    hintResize: t("Drag edges to resize", "拖动四边或四角缩放"),
    hintMenu: t("Right-click for menu", "右键打开快捷菜单"),
    statusRunning: t("Desktop clock is running", "桌面时钟运行中"),
    versionLabel: (version: string) => t(`Version ${version}`, `版本 ${version}`),
    platformLabel: platformLabel(platform),

    // Tabs
    tabAppearance: t("Appearance", "外观"),
    tabTypography: t("Typography", "字体"),
    tabTime: t("Time", "时间"),
    tabGeneral: t("General", "通用"),
    subtitleAppearance: t(
      "Pick a curated look, or tune every color and texture yourself.",
      "选择一种风格，或调出只属于你的颜色与质感。",
    ),
    subtitleTypography: t(
      "Type gives time its character. Choose a family, weight, size and spacing.",
      "字体会改变时间的气质。挑选字体、字重、大小与字距。",
    ),
    subtitleTime: t(
      "Decide how time is shown: hour system, seconds, date and colon.",
      "决定时间如何显示：时制、秒、日期与冒号。",
    ),
    subtitleGeneral: t(
      "Language, window behavior, launch at login and app information.",
      "语言、窗口行为、开机启动与应用信息。",
    ),

    // Live preview
    livePreview: t("Live preview", "实时预览"),
    dark: t("Dark", "深色"),
    light: t("Light", "浅色"),
    previewAccessibility: (name: string) => t(`${name} desktop preview`, `${name}桌面预览`),

    // Appearance
    stylePresets: t("Style Presets", "风格预设"),
    custom: t("Custom", "自定义"),
    textColor: t("Text Color", "文字颜色"),
    customColor: t("Custom", "自定义"),
    editRGB: t("Edit RGB / Hex", "编辑 RGB / 十六进制"),
    done: t("Done", "完成"),
    removeColor: t("Remove Color", "移除颜色"),
    rgbHint: t(
      "Enter red, green and blue (0–255) or a hex value.",
      "输入红、绿、蓝数值（0–255）或十六进制色值。",
    ),
    background: t("Background", "背景"),
    transparent: t("Transparent", "透明"),
    glass: t("Glass", "毛玻璃"),
    solid: t("Solid", "纯色"),
    transparentHint: t(
      "The clock floats directly over your desktop and windows, keeping only type and light.",
      "时钟直接浮在桌面与窗口之上，只保留文字与光影。",
    ),
    fill: t("Fill", "底色"),
    tintStrength: t("Tint strength", "着色强度"),
    opacity: t("Opacity", "不透明度"),
    cornerRadius: t("Corner radius", "圆角"),
    lightAndShadow: t("Shadows & Glow", "光影"),
    dropShadow: t("Drop shadow", "投影"),
    glow: t("Glow", "辉光"),
    lightHint: t(
      "Drop shadow adds depth; glow blooms in the text color — ideal for dark desktops and neon looks.",
      "投影增加层次感；辉光使用文字颜色向外晕染，适合深色桌面与霓虹风格。",
    ),
    myStyles: t("My Styles", "我的样式"),
    saveCurrentStyle: t("Save Current as Style", "将当前保存为样式"),
    savedStylesHint: t(
      "Save the current colors, font, size and clock position as your own style, then switch back to it anytime.",
      "把当前的颜色、字体、字号与时钟位置保存成自己的样式，之后随时一键切换回来。",
    ),
    savedStylesManageHint: t(
      "Click to apply · right-click to update, rename or delete",
      "点击应用 · 右击可更新、重命名或删除",
    ),
    updateStyle: t("Update with Current Look", "用当前外观更新"),
    renameStyle: t("Rename…", "重命名…"),
    deleteStyle: t("Delete Style", "删除样式"),
    renameStyleTitle: t("Rename Style", "重命名样式"),
    styleNamePlaceholder: t("Style name", "样式名称"),
    styleEditorHint: t(
      "Saves the current colors, typeface, size, background and clock position.",
      "会保存当前的颜色、字体、字号、背景与时钟位置。",
    ),
    save: t("Save", "保存"),
    defaultStyleName: (index: number) => t(`My Style ${index}`, `我的样式 ${index}`),
    presetName: (id: string) => {
      switch (id) {
        case "mist":
          return t("Mist", "晨雾");
        case "minimal":
          return t("Minimal", "极简");
        case "amber":
          return t("Amber", "暖阳");
        case "neon":
          return t("Neon", "霓虹");
        case "paper":
          return t("Paper", "纸感");
        case "ink":
          return t("Ink", "墨黑");
        default:
          return id;
      }
    },
    presetBlurb: (id: string) => {
      switch (id) {
        case "mist":
          return t("Soft glass", "柔和毛玻璃");
        case "minimal":
          return t("Pure white", "纯白无底");
        case "amber":
          return t("Warm glow", "琥珀微光");
        case "neon":
          return t("Mint neon", "薄荷荧光");
        case "paper":
          return t("Dark card", "深色卡片");
        case "ink":
          return t("For light desktops", "浅色桌面");
        default:
          return "";
      }
    },

    // Typography
    typeface: t("Typeface", "字体"),
    weight: t("Weight", "字重"),
    sizeAndTracking: t("Size & Tracking", "字号与字距"),
    fontSize: t("Size", "字号"),
    tracking: t("Tracking", "字距"),
    typographyTip: t(
      "Tip: you can also drag any edge or corner of the clock on the desktop to resize it freely.",
      "小技巧：在桌面上直接拖动时钟的四边或四角，也可以无级缩放大小。",
    ),
    boldBadge: "BOLD",
    dinSingleWeightNote: (familyName: string) =>
      t(
        `${familyName} only ships with a Bold weight, so it is selected automatically.`,
        `${familyName} 只提供粗体字重，已自动匹配。`,
      ),
    singleWeightNote: (familyName: string) =>
      t(
        `${familyName} only ships with one weight, so it is selected automatically.`,
        `${familyName} 只提供单一字重，已自动选中。`,
      ),
    systemFontTitle: t("System Font", "系统字体"),
    systemFontSubtitle: t(
      "Choose from every font installed on this computer",
      "从本机安装的所有字体中选择",
    ),
    systemFontSelected: t("Installed on this computer", "本机已安装字体"),
    systemFontBadge: t("System", "系统"),
    recentFonts: t("Recently Used", "最近使用"),
    recentFontsHint: t("Click to switch back · right-click to remove", "点击切换回来 · 右击可移除"),
    removeRecentFont: t("Remove from Recently Used", "从最近使用中移除"),
    chooseFont: t("Choose…", "选择…"),
    changeFont: t("Change…", "更换…"),
    searchFonts: t("Search fonts", "搜索字体"),
    fontPickerTitle: t("System Fonts", "系统字体"),
    fontCount: (count: number) => t(`${count} font families`, `${count} 个字体家族`),
    noMatchingFonts: (query: string) => t(`No fonts match “${query}”`, `没有匹配“${query}”的字体`),
    partialWeightsNote: (familyName: string) =>
      t(
        `${familyName} only includes some weights; other choices are matched to the closest style.`,
        `${familyName} 仅提供部分字重，其余会自动匹配最接近的样式。`,
      ),
    fontFamilyName: (family: ClockFontFamily) => {
      switch (family) {
        case "rounded":
          return t("System Rounded", "系统圆体");
        case "system":
          return t("System Sans", "系统无衬线");
        case "mono":
          return t("System Mono", "系统等宽");
        case "avenirNext":
          return "Avenir Next";
        case "dinAlternate":
          return "DIN Alternate";
        case "futura":
          return "Futura";
        case "georgia":
          return "Georgia";
        case "didot":
          return "Didot";
      }
    },
    fontFamilyTagline: (family: ClockFontFamily) => {
      switch (family) {
        case "rounded":
          return t("Soft · Modern", "柔和 · 现代");
        case "system":
          return t("Clean · Neutral", "干净 · 中性");
        case "mono":
          return t("Tabular · Geeky", "等宽 · 极客");
        case "avenirNext":
          return t("Geometric · Elegant", "几何 · 优雅");
        case "dinAlternate":
          return t("Instrument · Crisp", "仪表 · 硬朗");
        case "futura":
          return t("Retro · Futuristic", "复古 · 未来");
        case "georgia":
          return t("Serif · Bookish", "衬线 · 书卷");
        case "didot":
          return t("Contrast · Editorial", "高对比 · 时装");
      }
    },
    fontWeightName: (weight: ClockFontWeight) => {
      switch (weight) {
        case "light":
          return t("Light", "细体");
        case "regular":
          return t("Regular", "常规");
        case "medium":
          return t("Medium", "中等");
        case "semibold":
          return t("Semibold", "半粗");
        case "bold":
          return t("Bold", "粗体");
      }
    },
    pointValue: (value: number) => `${Math.round(value)} pt`,
    trackingValue: (value: number) => `${value >= 0 ? "+" : ""}${value.toFixed(1)} pt`,
    percentValue: (fraction: number) => `${Math.round(fraction * 100)}%`,

    // Time
    timeFormat: t("Time Format", "时间格式"),
    format24: t("24-hour", "24 小时制"),
    format12: t("12-hour", "12 小时制"),
    format24Description: t(
      "For example 19:22:27 — compact and direct, ideal for most desktops and work setups.",
      "例如 19:22:27，紧凑直观，适合大多数桌面与工作场景。",
    ),
    format12Description: t(
      "For example 7:22:27 PM — noon and midnight correctly show as 12, with an AM / PM marker.",
      "例如 7:22:27 PM，正午与午夜会正确显示为 12，并附带 AM / PM 标记。",
    ),
    whatToShow: t("What to Show", "显示内容"),
    showSeconds: t("Show seconds", "显示秒"),
    showSecondsSubtitle: t(
      "When off, only hours and minutes are shown and the clock gets narrower.",
      "关闭后仅显示 时:分，时钟会自动收窄。",
    ),
    blinkColon: t("Blink colon", "冒号闪烁"),
    blinkColonSubtitle: t(
      "The colon fades in and out every second for a subtle sense of rhythm.",
      "冒号每秒明暗交替，让时间更有呼吸感。",
    ),
    showDate: t("Show date", "显示日期"),
    showDateSubtitle: t(
      "Shows month and day beneath the time; the size scales with the clock.",
      "在时间下方显示「月日」，字号会随主字号自动缩放。",
    ),
    showWeekday: t("Show weekday", "显示星期"),
    showWeekdaySubtitle: t(
      "Only applies when the date is shown, e.g. “Dec 21 · Mon”.",
      "仅在显示日期时生效，例如「12月21日 · 周一」。",
    ),

    // General
    languageSection: t("Language", "语言"),
    languageSubtitle: t(
      "Interface language. Changes take effect immediately.",
      "界面语言，切换后立即生效。",
    ),
    windowSection: t("Window", "窗口"),
    lockPosition: t("Lock position", "锁定位置"),
    lockPositionSubtitle: t(
      "Disables moving and edge/corner resizing to prevent accidental changes. Right-click the clock to unlock it from the menu.",
      "开启后无法拖动，也禁用四边与四角的缩放，避免误触；右键时钟仍可打开菜单解锁。",
    ),
    position: t("Position", "位置"),
    positionSubtitle: t(
      "Move the clock to a preset spot on the display it is currently on. You can still drag it anywhere.",
      "将时钟移动到它当前所在显示器的预设位置；仍可随时自由拖动。",
    ),
    positionCurrentDisplay: (name: string) => t(`Current display: ${name}`, `当前显示器：${name}`),
    positionName,
    moveToPosition: (anchor: ClockScreenAnchor) =>
      zh ? `移动到${positionName(anchor)}` : `Move to ${positionName(anchor)}`,
    launchSection: t("Launch", "启动"),
    launchAtLogin: t("Launch at login", "登录时自动启动"),
    launchAtLoginSubtitle: t(
      "Show LumaClock automatically after you log in.",
      "登录后自动在桌面显示 LumaClock。",
    ),
    launchTip:
      platform === "macos"
        ? t(
            "Tip: move LumaClock into your Applications folder before enabling launch at login for a more reliable login item.",
            "提示：将 LumaClock 放入「应用程序」文件夹后再开启开机启动，登录项会更稳定。",
          )
        : platform === "windows"
          ? t(
              "LumaClock starts automatically when you sign in to Windows.",
              "登录 Windows 后会自动启动 LumaClock。",
            )
          : t(
              "LumaClock starts automatically when you sign in to your desktop session.",
              "登录桌面会话后会自动启动 LumaClock。",
            ),
    launchNeedsApproval: t(
      "Allow LumaClock in System Settings › General › Login Items.",
      "需要在「系统设置 › 通用 › 登录项」中允许 LumaClock。",
    ),
    openLoginItemsSettings: t("Open Login Items Settings", "打开登录项设置"),
    launchError: (detail: string) =>
      t(`Couldn’t change launch at login: ${detail}`, `无法修改开机启动：${detail}`),
    aboutDescription: t(
      "A quiet little clock for your desktop. Borderless and button-free, always on top across full-screen apps, and resizable from every edge.",
      "一只安静停在桌面上的小时钟。无边框、无按钮，跨全屏置顶，四边可缩放。",
    ),
    resetToDefaults: t("Reset to Defaults", "恢复默认设置"),
    quitApp: t("Quit LumaClock", "退出 LumaClock"),
    resetAlertTitle: t("Reset to default settings?", "恢复默认设置？"),
    resetAlertMessage: t(
      "Appearance, typography, time format, opacity and position lock will return to their original values. The clock stays where it is, and your language choice, saved custom colors and saved styles are kept.",
      "外观、字体、时间格式、透明度与锁定状态都会恢复为初始值，时钟位置保持不变，语言选择、已保存的自定义颜色与已保存的样式也会保留。",
    ),
    cancel: t("Cancel", "取消"),
    reset: t("Reset", "恢复默认"),

    // Clock context menu extras
    menuSettings: t("Settings…", "设置…"),
    menuAppearancePresets: t("Appearance Presets", "外观预设"),
    menuShowSeconds: t("Show Seconds", "显示秒"),
    menuBlinkColon: t("Blink Colon", "冒号闪烁"),
    menuShowDate: t("Show Date", "显示日期"),
    menuLockPosition: t("Lock Position", "锁定位置"),
    menuMoveToPosition: t("Move to Position", "移动到位置"),
    menuQuit: t("Quit LumaClock", "退出 LumaClock"),
  };
}

export type L10n = ReturnType<typeof createL10n>;
