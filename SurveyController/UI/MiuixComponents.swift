// Miuix 风格的基础展示组件（卡片、页头、指标、空状态与反馈）。

import SwiftUI

// MARK: - 品牌标记

struct MiuixMark: View {
    var size: CGFloat = 36

    var body: some View {
        Image(systemName: "checkmark.seal.fill")
            .font(.system(size: size * 0.46, weight: .semibold))
            .foregroundStyle(MiuixTheme.badgeInk)
            .frame(width: size, height: size)
            .background(MiuixTheme.badge, in: RoundedRectangle(cornerRadius: size * 0.30, style: .continuous))
            .accessibilityHidden(true)
    }
}

// MARK: - 页头

struct MiuixPageHeader: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(MiuixTheme.badgeInk)
                    .frame(width: 46, height: 46)
                    .background(MiuixTheme.badge, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(MiuixFont.pageTitle)
                    .foregroundStyle(MiuixTheme.ink)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle)
                        .font(MiuixFont.callout)
                        .foregroundStyle(MiuixTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - 指标

struct MiuixMetric: View {
    let title: String
    let value: String
    let icon: String
    var color = MiuixTheme.ink

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(MiuixTheme.primary)
                Text(title)
                    .font(MiuixFont.captionMedium)
                    .foregroundStyle(MiuixTheme.muted)
            }
            Text(value)
                .font(MiuixFont.numeric)
                .foregroundStyle(color)
                .contentTransition(.numericText())
        }
        .padding(.horizontal, 17)
        .padding(.vertical, 15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MiuixTheme.surface, in: RoundedRectangle(cornerRadius: MiuixRadius.section, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 卡片

struct MiuixCard<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    var minHeight: CGFloat? = nil
    @ViewBuilder var content: Content

    init(
        title: String,
        subtitle: String? = nil,
        icon: String? = nil,
        minHeight: CGFloat? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.minHeight = minHeight
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .center, spacing: 10) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(MiuixTheme.primary)
                        .frame(width: 28, height: 28)
                        .background(MiuixTheme.primaryContainer, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(MiuixFont.section)
                        .foregroundStyle(MiuixTheme.ink)
                        .accessibilityAddTraits(.isHeader)
                    if let subtitle {
                        Text(subtitle)
                            .font(MiuixFont.caption)
                            .foregroundStyle(MiuixTheme.muted)
                    }
                }
            }
            content
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
        .background(MiuixTheme.surface, in: RoundedRectangle(cornerRadius: MiuixRadius.card, style: .continuous))
    }
}

// MARK: - 小标签

struct MiuixBadge: View {
    let text: String
    var color: Color = MiuixTheme.primary
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon).font(.system(size: 10, weight: .semibold))
            }
            Text(text)
        }
        .font(.system(size: 11, weight: .semibold))
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.13), in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 提示条

struct MiuixNotice: View {
    let text: String
    var systemImage: String = "info.circle.fill"
    var tint: Color = MiuixTheme.primary
    var title: String? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            Image(systemName: systemImage)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 28, height: 28)
                .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                if let title {
                    Text(title)
                        .font(MiuixFont.bodyMedium)
                        .foregroundStyle(MiuixTheme.ink)
                }
                Text(text)
                    .font(MiuixFont.callout)
                    .foregroundStyle(title == nil ? tint : MiuixTheme.onSurfaceSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: MiuixRadius.section, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 空状态

struct MiuixEmptyState: View {
    let title: String
    let systemImage: String
    var message: String? = nil

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(MiuixTheme.primary)
                .frame(width: 56, height: 56)
                .background(MiuixTheme.primaryContainer, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .accessibilityHidden(true)
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(MiuixTheme.ink)
            if let message {
                Text(message)
                    .font(MiuixFont.callout)
                    .foregroundStyle(MiuixTheme.muted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 进度反馈

struct MiuixProgressBar: View {
    let progress: Double
    var tint: Color = MiuixTheme.primary
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(MiuixTheme.secondaryVariant)
                Capsule()
                    .fill(tint)
                    .frame(width: max(0, min(1, progress)) * proxy.size.width)
            }
        }
        .frame(height: height)
        .animation(MiuixMotion.standard, value: progress)
        .accessibilityElement()
        .accessibilityValue("\(Int(max(0, min(1, progress)) * 100))%")
    }
}

struct MiuixSpinner: View {
    var size: CGFloat = 17
    var tint: Color = MiuixTheme.primary
    @State private var rotating = false

    var body: some View {
        Circle()
            .trim(from: 0.10, to: 0.82)
            .stroke(tint, style: StrokeStyle(lineWidth: max(1.7, size * 0.11), lineCap: .round))
            .frame(width: size, height: size)
            .rotationEffect(.degrees(rotating ? 360 : 0))
            .onAppear {
                withAnimation(.linear(duration: 0.85).repeatForever(autoreverses: false)) {
                    rotating = true
                }
            }
            .accessibilityLabel("正在加载")
    }
}

// MARK: - 可选择行

struct MiuixSelectableRow<Content: View>: View {
    let selected: Bool
    let action: () -> Void
    @ViewBuilder var content: Content
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            content
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    selected ? MiuixTheme.primaryContainer : (hovering ? MiuixTheme.hover : Color.clear),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
                .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(MiuixMotion.standard, value: selected)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - 可折叠区域

struct MiuixDisclosure<Content: View>: View {
    let title: String
    @Binding var isExpanded: Bool
    @ViewBuilder var content: Content
    @State private var hovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation(MiuixMotion.spring) { isExpanded.toggle() }
            } label: {
                HStack(spacing: 8) {
                    Text(title)
                        .font(MiuixFont.bodyMedium)
                        .foregroundStyle(MiuixTheme.ink)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(MiuixTheme.muted)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
                .padding(.horizontal, 12)
                .frame(height: 36)
                .background(hovering ? MiuixTheme.hover : MiuixTheme.secondaryVariant,
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { hovering = $0 }
            .accessibilityValue(isExpanded ? "已展开" : "已收起")

            if isExpanded {
                content
                    .padding(.horizontal, 4)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}
