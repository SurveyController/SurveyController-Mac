// Miuix 设计令牌的 SwiftUI 原生移植。
// 颜色、圆角和排版数值对应 compose-miuix-ui/miuix 0.3 的默认主题，
// 并按 macOS 的窗口与字体环境做了适当收敛。

import AppKit
import SwiftUI

enum MiuixTheme {
    // MARK: - 基础色彩

    static let background = adaptive(0xF7F7F7, 0x000000)
    static let onBackground = adaptive(0x000000, 0xF2F2F2)
    static let surface = adaptive(0xFFFFFF, 0x242424)
    static let onSurface = adaptive(0x000000, 0xE6FFFFFF)
    static let onSurfaceSecondary = adaptive(0x000000, 0xFFFFFF, lightAlpha: 0.80, darkAlpha: 0.80)
    static let onSurfaceVariantSummary = adaptive(0x000000, 0xFFFFFF, lightAlpha: 0.60, darkAlpha: 0.50)
    static let onSurfaceVariantActions = adaptive(0x000000, 0xFFFFFF, lightAlpha: 0.40, darkAlpha: 0.40)

    static let primary = adaptive(0x3482FF, 0x277AF7)
    static let onPrimary = Color.white
    static let primaryVariant = adaptive(0x3482FF, 0x0073DD)
    static let primaryContainer = adaptive(0xEAF2FF, 0x2B3B54)
    static let onPrimaryContainer = adaptive(0x3482FF, 0x277AF7)

    static let secondary = adaptive(0xE6E6E6, 0x505050)
    static let onSecondary = Color.white
    static let secondaryVariant = adaptive(0xF0F0F0, 0x434343)
    static let onSecondaryVariant = adaptive(0x303030, 0xD9D9D9)
    static let secondaryContainer = adaptive(0xF0F0F0, 0x434343)
    static let onSecondaryContainer = adaptive(0xA9A9A9, 0x7C7C7C)
    static let secondaryContainerVariant = adaptive(0xF0F0F0, 0x4F4F4F)
    static let onSecondaryContainerVariant = adaptive(0xA8A8A8, 0x959595)

    static let tertiaryContainer = adaptive(0xEAF2FF, 0x2B3B54)
    static let onTertiaryContainer = adaptive(0x3482FF, 0x277AF7)
    static let tertiaryContainerVariant = adaptive(0xEAF2FF, 0x505050)

    static let disabledPrimary = adaptive(0xC2D9FF, 0x253E64)
    static let disabledOnPrimary = adaptive(0xEDF4FF, 0x677993)
    static let disabledPrimaryButton = adaptive(0xC2D9FF, 0x253E64)
    static let disabledOnPrimaryButton = adaptive(0xFFFFFF, 0x677893)
    static let disabledPrimarySlider = adaptive(0xB3D0FF, 0x445D82)
    static let disabledSecondary = adaptive(0xF2F2F2, 0x404040)
    static let disabledOnSecondary = adaptive(0xFCFCFC, 0x707070)
    static let disabledSecondaryVariant = adaptive(0xF2F2F2, 0x404040)
    static let disabledOnSecondaryVariant = adaptive(0xB2B2B2, 0x707170)
    static let disabledOnSurface = adaptive(0xB2B2B2, 0x666666)

    static let outline = adaptive(0xD9D9D9, 0x404040)
    static let dividerLine = adaptive(0xE0E0E0, 0x393939)
    static let surfaceContainer = adaptive(0xF9F9F9, 0x161616)
    static let onSurfaceContainer = adaptive(0x323232, 0xD0D0D0)
    static let onSurfaceContainerVariant = adaptive(0x959595, 0x737373)
    static let surfaceContainerHigh = adaptive(0xE8E8E8, 0x242424)
    static let onSurfaceContainerHigh = adaptive(0xA2A2A2, 0x666666)
    static let surfaceContainerHighest = adaptive(0xE8E8E8, 0x2D2D2D)
    static let onSurfaceContainerHighest = adaptive(0x000000, 0xE9E9E9)
    static let windowDimming = adaptive(0x000000, 0x000000, lightAlpha: 0.30, darkAlpha: 0.60)

    // MARK: - 应用语义色

    static let success = adaptive(0x2D7A4D, 0x81C995)
    static let warning = adaptive(0x9A5B13, 0xF0BB7D)
    static let danger = adaptive(0xC43D51, 0xF28B82)

    // MARK: - 旧令牌兼容别名（对外仍是 Miuix 语义）

    static let canvas = background
    static let toolbar = background
    static let panel = surface
    static let popup = surface
    static let sheet = background
    static let raised = secondaryVariant
    static let border = dividerLine
    static let panelOutline = Color.clear
    static let controlOutline = outline
    static let hover = secondaryVariant
    static let accent = primary
    static let onPrimaryButton = onPrimary
    static let disabledButton = disabledSecondaryVariant
    static let accentFill = tertiaryContainer
    static let stepSelection = surface
    static let badge = tertiaryContainer
    static let badgeInk = primary
    static let ink = onBackground
    static let muted = onSurfaceVariantSummary

    private static func adaptive(
        _ light: UInt32,
        _ dark: UInt32,
        lightAlpha: CGFloat = 1,
        darkAlpha: CGFloat = 1
    ) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            let value = isDark ? dark : light
            return NSColor(
                srgbRed: CGFloat((value >> 16) & 255) / 255,
                green: CGFloat((value >> 8) & 255) / 255,
                blue: CGFloat(value & 255) / 255,
                alpha: isDark ? darkAlpha : lightAlpha
            )
        })
    }
}

enum MiuixRadius {
    static let windowCard: CGFloat = 26
    static let card: CGFloat = 22
    static let section: CGFloat = 18
    static let field: CGFloat = 14
    static let control: CGFloat = 16
    static let chip: CGFloat = 18
    static let popover: CGFloat = 16
    static let small: CGFloat = 12
}

enum MiuixMotion {
    static let spring = Animation.spring(response: 0.34, dampingFraction: 0.82)
    static let quickSpring = Animation.spring(response: 0.24, dampingFraction: 0.80)
    static let standard = Animation.easeInOut(duration: 0.20)
    static let slow = Animation.easeInOut(duration: 0.30)
}

enum MiuixFont {
    static let display = Font.system(size: 32, weight: .bold)
    static let pageTitle = Font.system(size: 28, weight: .bold)
    static let title = Font.system(size: 20, weight: .semibold)
    static let section = Font.system(size: 16, weight: .semibold)
    static let body = Font.system(size: 15, weight: .regular)
    static let bodyMedium = Font.system(size: 15, weight: .medium)
    static let callout = Font.system(size: 14, weight: .regular)
    static let caption = Font.system(size: 12, weight: .regular)
    static let captionMedium = Font.system(size: 12, weight: .medium)
    static let button = Font.system(size: 14, weight: .semibold)
    static let numeric = Font.system(size: 28, weight: .semibold, design: .monospaced)
    static let numericSmall = Font.system(size: 14, weight: .medium, design: .monospaced)
}

extension View {
    /// Miuix 的平滑圆角面板：纯色表面，不加描边，由背景对比形成层级。
    func miuixPanel(radius: CGFloat = MiuixRadius.card) -> some View {
        foregroundStyle(MiuixTheme.onBackground, MiuixTheme.onSurfaceSecondary)
            .background(MiuixTheme.surface, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }

    /// 输入框底座 + 聚焦时的高亮描边，带轻微过渡。
    func miuixField(focused: Bool, radius: CGFloat = MiuixRadius.field) -> some View {
        background(MiuixTheme.secondaryVariant, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        focused ? MiuixTheme.primary : MiuixTheme.outline.opacity(0.70),
                        lineWidth: focused ? 1.5 : 0.5
                    )
                    .allowsHitTesting(false)
            }
            .animation(MiuixMotion.standard, value: focused)
    }

    func miuixWindowBackground() -> some View {
        background(MiuixTheme.background)
    }
}

