// Miuix 交互控件的 SwiftUI 原生移植：按钮、开关、滑块、分段选择与步进器。

import SwiftUI

// MARK: - Buttons

enum MiuixButtonRole {
    case primary
    case secondary
    case tinted
    case text
    case danger
    case link
}

enum MiuixButtonSize {
    case small
    case medium
    case large

    var height: CGFloat {
        switch self {
        case .small: 28
        case .medium: 34
        case .large: 42
        }
    }

    var horizontalPadding: CGFloat {
        switch self {
        case .small: 10
        case .medium: 14
        case .large: 18
        }
    }

    var font: Font {
        switch self {
        case .small: .system(size: 12, weight: .semibold)
        case .medium: MiuixFont.button
        case .large: .system(size: 15, weight: .semibold)
        }
    }
}

struct MiuixButtonStyle: ButtonStyle {
    var role: MiuixButtonRole = .secondary
    var size: MiuixButtonSize = .medium

    func makeBody(configuration: Configuration) -> some View {
        MiuixButtonStyleBody(configuration: configuration, role: role, size: size)
    }
}

private struct MiuixButtonStyleBody: View {
    let configuration: ButtonStyleConfiguration
    let role: MiuixButtonRole
    let size: MiuixButtonSize
    @Environment(\.isEnabled) private var isEnabled
    @State private var hovering = false

    var body: some View {
        configuration.label
            .font(size.font)
            .foregroundStyle(foreground)
            .padding(.horizontal, horizontalPadding)
            .frame(minHeight: size.height)
            .background(background, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                if role == .secondary || role == .tinted {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(MiuixTheme.outline.opacity(isEnabled ? 0.55 : 0.25), lineWidth: 0.5)
                        .allowsHitTesting(false)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.82 : 1)
            .animation(MiuixMotion.quickSpring, value: configuration.isPressed)
            .animation(MiuixMotion.standard, value: hovering)
            .onHover { hovering = $0 && isEnabled }
    }

    private var cornerRadius: CGFloat {
        role == .link || role == .text ? 10 : 14
    }

    private var horizontalPadding: CGFloat {
        if role == .link { return 6 }
        if role == .text { return size == .small ? 7 : 10 }
        return size == .small ? max(8, size.horizontalPadding - 2) : size.horizontalPadding
    }

    private var foreground: Color {
        guard isEnabled else {
            switch role {
            case .primary: return MiuixTheme.disabledOnPrimaryButton
            case .secondary: return MiuixTheme.disabledOnSecondaryVariant
            case .tinted, .text, .link: return MiuixTheme.disabledOnSecondaryVariant
            case .danger: return MiuixTheme.disabledOnSecondaryVariant
            }
        }
        switch role {
        case .primary: return MiuixTheme.onPrimary
        case .secondary: return MiuixTheme.onSecondaryVariant
        case .tinted: return MiuixTheme.primary
        case .text, .link: return MiuixTheme.primary
        case .danger: return MiuixTheme.danger
        }
    }

    private var background: Color {
        guard isEnabled else {
            return role == .primary ? MiuixTheme.disabledPrimaryButton : MiuixTheme.disabledSecondaryVariant
        }
        switch role {
        case .primary:
            return hovering ? MiuixTheme.primary.opacity(0.88) : MiuixTheme.primary
        case .secondary:
            return hovering ? MiuixTheme.secondaryContainerVariant : MiuixTheme.secondaryVariant
        case .tinted:
            return hovering ? MiuixTheme.primaryContainer.opacity(0.82) : MiuixTheme.primaryContainer
        case .text, .link:
            return hovering ? MiuixTheme.hover : .clear
        case .danger:
            return hovering ? MiuixTheme.danger.opacity(0.20) : MiuixTheme.danger.opacity(0.13)
        }
    }
}

struct MiuixIconButtonStyle: ButtonStyle {
    var size: CGFloat = 30
    var tint: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        MiuixIconButtonStyleBody(configuration: configuration, size: size, tint: tint)
    }
}

private struct MiuixIconButtonStyleBody: View {
    let configuration: ButtonStyleConfiguration
    let size: CGFloat
    let tint: Color?
    @Environment(\.isEnabled) private var isEnabled
    @State private var hovering = false

    var body: some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(isEnabled ? (tint ?? MiuixTheme.onSurfaceSecondary) : MiuixTheme.disabledOnSecondaryVariant)
            .frame(width: size, height: size)
            .background(hovering && isEnabled ? MiuixTheme.hover : .clear, in: Circle())
            .contentShape(Circle())
            .scaleEffect(configuration.isPressed ? 0.88 : 1)
            .opacity(configuration.isPressed ? 0.72 : 1)
            .animation(MiuixMotion.quickSpring, value: configuration.isPressed)
            .animation(MiuixMotion.standard, value: hovering)
            .onHover { hovering = $0 && isEnabled }
    }
}

extension View {
    func miuixButton(_ role: MiuixButtonRole = .secondary, size: MiuixButtonSize = .medium) -> some View {
        buttonStyle(MiuixButtonStyle(role: role, size: size))
    }

    func miuixIconButton(size: CGFloat = 30, tint: Color? = nil) -> some View {
        buttonStyle(MiuixIconButtonStyle(size: size, tint: tint))
    }
}

// MARK: - Toggle

/// 仅作为开关外观；交互由外层 ToggleStyle 的 Button 承担，以保留禁用语义与键盘行为。
struct MiuixSwitch: View {
    let isOn: Bool
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack(alignment: .leading) {
            Capsule()
                .fill(isOn ? MiuixTheme.primary : (colorScheme == .dark ? Color.white.opacity(0.24) : Color.black.opacity(0.17)))
            Circle()
                .fill(Color.white)
                .frame(width: 21, height: 21)
                .shadow(color: .black.opacity(0.16), radius: 1.5, y: 1)
                .padding(2.5)
                .offset(x: isOn ? 20 : 0)
        }
        .frame(width: 47, height: 26)
        .animation(MiuixMotion.spring, value: isOn)
        .accessibilityHidden(true)
    }
}

struct MiuixToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        MiuixToggleStyleBody(configuration: configuration)
    }
}

private struct MiuixToggleStyleBody: View {
    let configuration: ToggleStyleConfiguration
    @Environment(\.isEnabled) private var isEnabled
    @State private var hovering = false

    var body: some View {
        Button {
            withAnimation(MiuixMotion.spring) {
                configuration.isOn.toggle()
            }
        } label: {
            HStack(alignment: .center, spacing: 12) {
                configuration.label
                    .font(MiuixFont.body)
                    .foregroundStyle(isEnabled ? MiuixTheme.onBackground : MiuixTheme.disabledOnSecondaryVariant)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 12)
                MiuixSwitch(isOn: configuration.isOn)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(minHeight: 38)
            .background(hovering && isEnabled ? MiuixTheme.hover : .clear,
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .onHover { hovering = $0 && isEnabled }
        .animation(MiuixMotion.standard, value: hovering)
        .accessibilityValue(configuration.isOn ? "已开启" : "已关闭")
    }
}

extension ToggleStyle where Self == MiuixToggleStyle {
    static var miuix: MiuixToggleStyle { MiuixToggleStyle() }
}

// MARK: - Slider

/// Miuix 风格的填充式滑块：大圆角轨道、弹性手柄、悬停与拖拽反馈。
struct MiuixSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    var tint: Color = MiuixTheme.primary
    var enabled: Bool = true
    var height: CGFloat = 24

    @State private var dragging = false
    @State private var hovering = false
    @Environment(\.isEnabled) private var isEnabled

    init(value: Binding<Double>, in range: ClosedRange<Double>, tint: Color = MiuixTheme.primary, enabled: Bool = true) {
        self._value = value
        self.range = range
        self.tint = tint
        self.enabled = enabled
    }

    var body: some View {
        GeometryReader { proxy in
            let width = max(1, proxy.size.width)
            let trackHeight: CGFloat = 8
            let knob = dragging ? 19.0 : (hovering ? 18.0 : 16.0)
            let travel = max(1, width - knob)
            let span = range.upperBound - range.lowerBound
            let fraction = span == 0 ? 0 : min(1, max(0, (value - range.lowerBound) / span))
            let knobX = fraction * travel

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(MiuixTheme.secondaryVariant)
                    .frame(height: trackHeight)
                Capsule()
                    .fill(isOn ? tint : MiuixTheme.disabledPrimarySlider)
                    .frame(width: max(trackHeight, fraction * width), height: trackHeight)
                Circle()
                    .fill(Color.white)
                    .frame(width: knob, height: knob)
                    .overlay {
                        Circle().strokeBorder(isOn ? tint : MiuixTheme.disabledOnSecondaryVariant, lineWidth: 1.5)
                    }
                    .shadow(color: .black.opacity(dragging ? 0.24 : 0.12), radius: dragging ? 4 : 2, y: 1)
                    .offset(x: knobX)
            }
            .frame(height: proxy.size.height)
            .contentShape(Rectangle())
            .onHover { hovering = $0 && isOn }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        guard isOn else { return }
                        dragging = true
                        let fraction = min(1, max(0, (gesture.location.x - knob / 2) / travel))
                        value = range.lowerBound + fraction * span
                    }
                    .onEnded { _ in dragging = false }
            )
            .animation(MiuixMotion.quickSpring, value: dragging)
            .animation(MiuixMotion.quickSpring, value: hovering)
            .animation(dragging ? nil : MiuixMotion.standard, value: value)
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityValue(String(format: "%.0f", value))
        .accessibilityAdjustableAction { direction in
            let delta = max((range.upperBound - range.lowerBound) / 100, 0.01)
            switch direction {
            case .increment: value = min(range.upperBound, value + delta)
            case .decrement: value = max(range.lowerBound, value - delta)
            @unknown default: break
            }
        }
    }

    private var isOn: Bool { enabled && isEnabled }
}

// MARK: - Segmented control

struct MiuixSegmentOption<Value: Hashable>: Identifiable {
    let value: Value
    let title: String
    var systemImage: String? = nil
    var id: Value { value }
}

struct MiuixSegmentedControl<Value: Hashable>: View {
    let options: [MiuixSegmentOption<Value>]
    @Binding var selection: Value
    @Namespace private var selectionNamespace

    init(selection: Binding<Value>, options: [MiuixSegmentOption<Value>]) {
        self._selection = selection
        self.options = options
    }

    var body: some View {
        HStack(spacing: 3) {
            ForEach(options) { option in
                let isSelected = option.value == selection
                Button {
                    withAnimation(MiuixMotion.spring) {
                        selection = option.value
                    }
                } label: {
                    HStack(spacing: 5) {
                        if let systemImage = option.systemImage {
                            Image(systemName: systemImage).font(.system(size: 11, weight: .semibold))
                        }
                        Text(option.title)
                            .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                    }
                    .foregroundStyle(isSelected ? MiuixTheme.onPrimary : MiuixTheme.onSecondaryVariant)
                    .frame(maxWidth: .infinity)
                    .frame(height: 31)
                    .background {
                        if isSelected {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(MiuixTheme.primary)
                                .matchedGeometryEffect(id: "miuixSegmentSelection", in: selectionNamespace)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(MiuixTheme.secondaryVariant, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Option rows and menu pickers

struct MiuixRadioGroup<Value: Hashable>: View {
    let options: [MiuixSegmentOption<Value>]
    @Binding var selection: Value

    var body: some View {
        VStack(spacing: 2) {
            ForEach(options) { option in
                let isSelected = option.value == selection
                Button {
                    withAnimation(MiuixMotion.quickSpring) { selection = option.value }
                } label: {
                    HStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .strokeBorder(isSelected ? MiuixTheme.primary : MiuixTheme.outline, lineWidth: 1.5)
                                .frame(width: 18, height: 18)
                            if isSelected {
                                Circle()
                                    .fill(MiuixTheme.primary)
                                    .frame(width: 9, height: 9)
                                    .transition(.scale.combined(with: .opacity))
                            }
                        }
                        Text(option.title)
                            .font(MiuixFont.body)
                            .foregroundStyle(isSelected ? MiuixTheme.onBackground : MiuixTheme.onSurfaceSecondary)
                        Spacer(minLength: 8)
                    }
                    .padding(.horizontal, 10)
                    .frame(minHeight: 34)
                    .contentShape(Rectangle())
                }
                .buttonStyle(MiuixRadioRowStyle(isSelected: isSelected))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}

private struct MiuixRadioRowStyle: ButtonStyle {
    let isSelected: Bool
    @State private var hovering = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                hovering && !isSelected ? MiuixTheme.hover : Color.clear,
                in: RoundedRectangle(cornerRadius: 11, style: .continuous)
            )
            .opacity(configuration.isPressed ? 0.72 : 1)
            .animation(MiuixMotion.standard, value: hovering)
            .onHover { hovering = $0 }
    }
}

struct MiuixMenuPicker<Value: Hashable>: View {
    let label: String?
    let options: [MiuixSegmentOption<Value>]
    @Binding var selection: Value
    @State private var presented = false
    @State private var hovering = false

    init(
        label: String? = nil,
        options: [MiuixSegmentOption<Value>],
        selection: Binding<Value>
    ) {
        self.label = label
        self.options = options
        self._selection = selection
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let label {
                Text(label)
                    .font(MiuixFont.captionMedium)
                    .foregroundStyle(MiuixTheme.muted)
            }
            Button {
                presented.toggle()
            } label: {
                HStack(spacing: 8) {
                    Text(selectedTitle)
                        .font(MiuixFont.body)
                        .foregroundStyle(MiuixTheme.ink)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(MiuixTheme.muted)
                        .rotationEffect(.degrees(presented ? 180 : 0))
                        .animation(MiuixMotion.quickSpring, value: presented)
                }
                .padding(.horizontal, 12)
                .frame(minHeight: 34)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(hovering ? MiuixTheme.secondaryContainerVariant : MiuixTheme.secondaryVariant,
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(
                            presented ? MiuixTheme.primary : MiuixTheme.outline.opacity(0.70),
                            lineWidth: presented ? 1.5 : 0.5
                        )
                        .allowsHitTesting(false)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { hovering = $0 }
            .animation(MiuixMotion.standard, value: hovering)
            .popover(isPresented: $presented, arrowEdge: .bottom) {
                ScrollView {
                    VStack(spacing: 2) {
                        ForEach(options) { option in
                            let selected = option.value == selection
                            MiuixSelectableRow(selected: selected, action: {
                                withAnimation(MiuixMotion.quickSpring) {
                                    selection = option.value
                                }
                                presented = false
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(MiuixTheme.primary)
                                        .opacity(selected ? 1 : 0)
                                        .frame(width: 16)
                                    Text(option.title)
                                        .font(.system(size: 13, weight: selected ? .semibold : .regular))
                                        .foregroundStyle(selected ? MiuixTheme.primary : MiuixTheme.ink)
                                        .lineLimit(1)
                                    Spacer(minLength: 0)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                    .padding(6)
                }
                .frame(width: 270)
                .frame(maxHeight: 330)
                .background(MiuixTheme.surface)
            }
            .accessibilityLabel(label ?? selectedTitle)
            .accessibilityValue(selectedTitle)
        }
    }

    private var selectedTitle: String {
        options.first { $0.value == selection }?.title ?? options.first?.title ?? "请选择"
    }
}

// MARK: - Stepper

struct MiuixStepper: View {
    let title: String?
    @Binding var value: Int
    let range: ClosedRange<Int>
    var step: Int = 1
    var suffix: String = ""
    var compact: Bool = false

    init(title: String? = nil, value: Binding<Int>, in range: ClosedRange<Int>, step: Int = 1, suffix: String = "", compact: Bool = false) {
        self.title = title
        self._value = value
        self.range = range
        self.step = step
        self.suffix = suffix
        self.compact = compact
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            if let title {
                Text(title)
                    .font(MiuixFont.body)
                    .foregroundStyle(MiuixTheme.ink)
                Spacer(minLength: 8)
            }
            HStack(spacing: 6) {
                Button {
                    withAnimation(MiuixMotion.quickSpring) {
                        value = max(range.lowerBound, value - step)
                    }
                } label: {
                    Image(systemName: "minus")
                }
                .buttonStyle(MiuixStepperButtonStyle())
                .disabled(value <= range.lowerBound)
                .accessibilityLabel("减少\(title ?? "")")

                HStack(spacing: 3) {
                    TextField("", value: clampedValue, format: .number.grouping(.never))
                        .textFieldStyle(.plain)
                        .font(.system(size: 15, weight: .semibold, design: .monospaced))
                        .multilineTextAlignment(.center)
                        .frame(width: compact ? 42 : 52)
                        .accessibilityLabel(title ?? "数值")
                    if !suffix.isEmpty {
                        Text(suffix)
                            .font(MiuixFont.caption)
                            .foregroundStyle(MiuixTheme.muted)
                    }
                }
                .padding(.horizontal, 8)
                .frame(height: 32)
                .background(MiuixTheme.secondaryVariant, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                Button {
                    withAnimation(MiuixMotion.quickSpring) {
                        value = min(range.upperBound, value + step)
                    }
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(MiuixStepperButtonStyle())
                .disabled(value >= range.upperBound)
                .accessibilityLabel("增加\(title ?? "")")
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var clampedValue: Binding<Int> {
        Binding(
            get: { value },
            set: { newValue in
                value = min(range.upperBound, max(range.lowerBound, newValue))
            }
        )
    }
}

private struct MiuixStepperButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @State private var hovering = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(isEnabled ? MiuixTheme.primary : MiuixTheme.disabledOnSecondaryVariant)
            .frame(width: 30, height: 30)
            .background(
                (hovering && isEnabled ? MiuixTheme.primaryContainer : MiuixTheme.secondaryVariant),
                in: Circle()
            )
            .contentShape(Circle())
            .scaleEffect(configuration.isPressed ? 0.88 : 1)
            .animation(MiuixMotion.quickSpring, value: configuration.isPressed)
            .animation(MiuixMotion.standard, value: hovering)
            .onHover { hovering = $0 && isEnabled }
    }
}

// MARK: - Input fields

/// 带聚焦描边、可选前置图标的单/多行文本输入框。
struct MiuixTextField: View {
    let title: String?
    let prompt: String
    @Binding var text: String
    var systemImage: String? = nil
    var axis: Axis = .horizontal
    var lineLimit: ClosedRange<Int>? = nil
    var monospaced: Bool = false
    var onSubmit: (() -> Void)? = nil

    @FocusState private var focused: Bool

    init(
        _ title: String? = nil,
        prompt: String = "",
        text: Binding<String>,
        systemImage: String? = nil,
        axis: Axis = .horizontal,
        lineLimit: ClosedRange<Int>? = nil,
        monospaced: Bool = false,
        onSubmit: (() -> Void)? = nil
    ) {
        self.title = title
        self.prompt = prompt
        self._text = text
        self.systemImage = systemImage
        self.axis = axis
        self.lineLimit = lineLimit
        self.monospaced = monospaced
        self.onSubmit = onSubmit
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let title {
                Text(title)
                    .font(MiuixFont.captionMedium)
                    .foregroundStyle(MiuixTheme.muted)
            }
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(MiuixTheme.muted)
                        .accessibilityHidden(true)
                }
                inputField
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(minHeight: 36)
            .miuixField(focused: focused, radius: 12)
        }
    }

    @ViewBuilder
    private var inputField: some View {
        if axis == .vertical {
            TextField(prompt, text: $text, axis: .vertical)
                .lineLimit(lineLimit ?? 1...Int.max)
                .textFieldStyle(.plain)
                .focused($focused)
                .font(monospaced ? .system(size: 14, design: .monospaced) : MiuixFont.body)
                .foregroundStyle(MiuixTheme.ink)
                .accessibilityLabel(title ?? (prompt.isEmpty ? "输入" : prompt))
                .onSubmit { onSubmit?() }
        } else {
            TextField(prompt, text: $text)
                .textFieldStyle(.plain)
                .focused($focused)
                .font(monospaced ? .system(size: 14, design: .monospaced) : MiuixFont.body)
                .foregroundStyle(MiuixTheme.ink)
                .accessibilityLabel(title ?? (prompt.isEmpty ? "输入" : prompt))
                .onSubmit { onSubmit?() }
        }
    }
}

struct MiuixSecureField: View {
    let title: String?
    let prompt: String
    @Binding var text: String
    @FocusState private var focused: Bool

    init(_ title: String? = nil, prompt: String = "", text: Binding<String>) {
        self.title = title
        self.prompt = prompt
        self._text = text
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let title {
                Text(title)
                    .font(MiuixFont.captionMedium)
                    .foregroundStyle(MiuixTheme.muted)
            }
            SecureField(prompt, text: $text)
                .textFieldStyle(.plain)
                .focused($focused)
                .font(MiuixFont.body)
                .foregroundStyle(MiuixTheme.ink)
                .accessibilityLabel(title ?? (prompt.isEmpty ? "输入" : prompt))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(minHeight: 36)
                .miuixField(focused: focused, radius: 12)
        }
    }
}

struct MiuixIntField: View {
    let title: String?
    @Binding var value: Int
    var prompt: String = ""
    var width: CGFloat? = nil
    var suffix: String = ""
    @FocusState private var focused: Bool

    init(_ title: String? = nil, value: Binding<Int>, prompt: String = "", width: CGFloat? = nil, suffix: String = "") {
        self.title = title
        self._value = value
        self.prompt = prompt
        self.width = width
        self.suffix = suffix
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let title {
                Text(title)
                    .font(MiuixFont.captionMedium)
                    .foregroundStyle(MiuixTheme.muted)
            }
            HStack(spacing: 6) {
                TextField(prompt, value: $value, format: .number.grouping(.never))
                    .textFieldStyle(.plain)
                    .focused($focused)
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundStyle(MiuixTheme.ink)
                    .accessibilityLabel(title ?? (prompt.isEmpty ? "数值" : prompt))
                if !suffix.isEmpty {
                    Text(suffix)
                        .font(MiuixFont.caption)
                        .foregroundStyle(MiuixTheme.muted)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(width: width, alignment: .leading)
            .frame(minHeight: 36, alignment: .leading)
            .miuixField(focused: focused, radius: 12)
        }
    }
}

struct MiuixOptionalIntField: View {
    let title: String?
    @Binding var value: Int?
    var prompt: String = ""
    var width: CGFloat? = nil
    @FocusState private var focused: Bool

    init(_ title: String? = nil, value: Binding<Int?>, prompt: String = "", width: CGFloat? = nil) {
        self.title = title
        self._value = value
        self.prompt = prompt
        self.width = width
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let title {
                Text(title)
                    .font(MiuixFont.captionMedium)
                    .foregroundStyle(MiuixTheme.muted)
            }
            TextField(prompt, value: $value, format: .number.grouping(.never))
                .textFieldStyle(.plain)
                .focused($focused)
                .font(.system(size: 14, weight: .medium, design: .monospaced))
                .foregroundStyle(MiuixTheme.ink)
                .accessibilityLabel(title ?? (prompt.isEmpty ? "数值" : prompt))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(width: width, alignment: .leading)
                .frame(minHeight: 36, alignment: .leading)
                .miuixField(focused: focused, radius: 12)
        }
    }
}

struct MiuixDoubleField: View {
    let title: String?
    @Binding var value: Double
    var prompt: String = ""
    var width: CGFloat? = nil
    @FocusState private var focused: Bool

    init(_ title: String? = nil, value: Binding<Double>, prompt: String = "", width: CGFloat? = nil) {
        self.title = title
        self._value = value
        self.prompt = prompt
        self.width = width
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let title {
                Text(title)
                    .font(MiuixFont.captionMedium)
                    .foregroundStyle(MiuixTheme.muted)
            }
            TextField(prompt, value: $value, format: .number)
                .textFieldStyle(.plain)
                .focused($focused)
                .font(.system(size: 14, weight: .medium, design: .monospaced))
                .foregroundStyle(MiuixTheme.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(width: width, alignment: .leading)
            .frame(minHeight: 36, alignment: .leading)
                .miuixField(focused: focused, radius: 12)
        }
    }
}

// MARK: - Tile buttons

struct MiuixTileButtonStyle: ButtonStyle {
    var radius: CGFloat = MiuixRadius.card

    func makeBody(configuration: Configuration) -> some View {
        MiuixTileButtonStyleBody(configuration: configuration, radius: radius)
    }
}

private struct MiuixTileButtonStyleBody: View {
    let configuration: ButtonStyleConfiguration
    let radius: CGFloat
    @Environment(\.isEnabled) private var isEnabled
    @State private var hovering = false

    var body: some View {
        configuration.label
            .padding(.horizontal, 17)
            .padding(.vertical, 15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                hovering && isEnabled ? MiuixTheme.secondaryVariant : MiuixTheme.surface,
                in: RoundedRectangle(cornerRadius: radius, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(MiuixTheme.outline.opacity(isEnabled ? 0.30 : 0.16), lineWidth: 0.5)
                    .allowsHitTesting(false)
            }
            .contentShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .opacity(configuration.isPressed ? 0.82 : (isEnabled ? 1 : 0.55))
            .scaleEffect(configuration.isPressed ? 0.992 : 1)
            .animation(MiuixMotion.quickSpring, value: configuration.isPressed)
            .animation(MiuixMotion.standard, value: hovering)
            .onHover { hovering = $0 && isEnabled }
    }
}

extension View {
    func miuixTileButton(radius: CGFloat = MiuixRadius.card) -> some View {
        buttonStyle(MiuixTileButtonStyle(radius: radius))
    }
}
