// 联动占比滑块组（对标桌面端 ratio_slider.py + 安卓端 RatioSliders.kt 的增强版）：
// 拖动任一项，其余「未锁定」项按原比例自动补足，总和恒为 100%；
// 顶部分布预览条 + 均分按钮 + 每项锁定 + 百分比点击精确输入；5% 步进吸附。
// 滑杆使用 Miuix 风格的填充式轨道与弹性手柄。

import SwiftUI

// MARK: - 分布预览条

struct DistributionBar: View {
    let values: [Int]

    static let palette: [Color] = [
        Color(red: 0.20, green: 0.51, blue: 1.00),
        Color(red: 0.48, green: 0.62, blue: 0.91),
        Color(red: 0.90, green: 0.63, blue: 0.36),
        Color(red: 0.36, green: 0.72, blue: 0.65),
        Color(red: 0.60, green: 0.48, blue: 0.82),
        Color(red: 0.89, green: 0.71, blue: 0.36),
        Color(red: 0.36, green: 0.56, blue: 0.66),
        Color(red: 0.76, green: 0.55, blue: 0.61),
    ]

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 0) {
                ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                    if value > 0 {
                        Rectangle()
                            .fill(Self.palette[index % Self.palette.count])
                            .frame(width: proxy.size.width * CGFloat(value) / 100.0)
                    }
                }
            }
            .clipShape(Capsule())
        }
        .frame(height: 10)
    }
}

// MARK: - 联动滑块组

struct RatioSliders: View {
    let labels: [String]
    let values: [Int]              // 展示值（总和恒 100，由外部用 normalizeTo100 归一后传入）
    let locked: Set<Int>
    let onChange: ([Int]) -> Void
    let onToggleLock: ((Int) -> Void)?

    @State private var editingIndex: Int? = nil
    @State private var editText: String = ""

    init(
        labels: [String],
        values: [Int],
        locked: Set<Int> = [],
        onToggleLock: ((Int) -> Void)? = nil,
        onChange: @escaping ([Int]) -> Void
    ) {
        self.labels = labels
        self.values = values
        self.locked = locked
        self.onToggleLock = onToggleLock
        self.onChange = onChange
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                DistributionBar(values: values)
                Button {
                    withAnimation(MiuixMotion.quickSpring) {
                        onChange(RatioSliderMath.evenSplit(labels.count))
                    }
                } label: {
                    Label("均分", systemImage: "arrow.2.squarepath")
                }
                .miuixButton(.secondary, size: .small)
            }

            ForEach(Array(labels.enumerated()), id: \.offset) { index, label in
                sliderRow(index: index, label: label)
            }
        }
        .sheet(item: Binding(
            get: { editingIndex.map { EditTarget(index: $0) } },
            set: { editingIndex = $0?.index }
        )) { target in
            editSheet(target)
        }
    }

    private func sliderRow(index: Int, label: String) -> some View {
        let isLocked = locked.contains(index)
        let tint = DistributionBar.palette[index % DistributionBar.palette.count]

        return HStack(spacing: 9) {
            Text(label.isEmpty ? "选项\(index + 1)" : label)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(width: 136, alignment: .leading)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(isLocked ? MiuixTheme.muted : MiuixTheme.ink)

            if let onToggleLock {
                Button {
                    withAnimation(MiuixMotion.quickSpring) { onToggleLock(index) }
                } label: {
                    Image(systemName: isLocked ? "lock.fill" : "lock.open")
                }
                .miuixIconButton(size: 26, tint: isLocked ? tint : MiuixTheme.muted)
                .help(isLocked ? "已锁定（拖动其他项时保持不变）" : "未锁定")
                .accessibilityLabel(isLocked ? "解除锁定 \(label)" : "锁定 \(label)")
            }

            MiuixSlider(
                value: Binding(
                    get: { Double(values[index]) / 100.0 },
                    set: { fraction in
                        let target = RatioSliderMath.roundToStep(fraction * 100)
                        onChange(RatioSliderMath.redistribute(values, changed: index, newValueRaw: target, locked: locked))
                    }
                ),
                in: 0...1,
                tint: tint,
                enabled: !isLocked
            )

            Button {
                guard !isLocked else { return }
                editText = String(values[index])
                editingIndex = index
            } label: {
                Text("\(values[index])%")
                    .monospacedDigit()
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 40, alignment: .trailing)
            }
            .miuixButton(.text, size: .small)
            .disabled(isLocked)
            .help("点击精确输入")
            .accessibilityLabel("\(label) 占 \(values[index])%，点击精确输入")
        }
    }

    private struct EditTarget: Identifiable {
        let index: Int
        var id: Int { index }
    }

    private func editSheet(_ target: EditTarget) -> some View {
        let label = labels.indices.contains(target.index) ? labels[target.index] : "选项\(target.index + 1)"
        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: "percent")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(MiuixTheme.primary)
                    .frame(width: 34, height: 34)
                    .background(MiuixTheme.primaryContainer, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("设置占比")
                        .font(MiuixFont.section)
                    Text(label.isEmpty ? "选项\(target.index + 1)" : label)
                        .font(MiuixFont.caption)
                        .foregroundStyle(MiuixTheme.muted)
                        .lineLimit(1)
                }
            }
            HStack(alignment: .bottom, spacing: 8) {
                MiuixTextField(prompt: "0 - 100", text: $editText)
                    .frame(width: 140)
                Text("%")
                    .font(MiuixFont.body)
                    .foregroundStyle(MiuixTheme.muted)
                    .padding(.bottom, 10)
                Spacer()
            }
            HStack(spacing: 8) {
                Spacer()
                Button("取消") { editingIndex = nil }
                    .miuixButton(.secondary)
                Button("确定") {
                    if let v = Int(editText.filter(\.isNumber)) {
                        withAnimation(MiuixMotion.quickSpring) {
                            onChange(RatioSliderMath.redistribute(
                                values, changed: target.index, newValueRaw: v, locked: locked
                            ))
                        }
                    }
                    editingIndex = nil
                }
                .miuixButton(.primary)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 390)
        .background(MiuixTheme.background)
        .tint(MiuixTheme.primary)
    }
}

// MARK: - 多选「命中概率」独立滑杆（0-100 各自独立，不归一化）

struct HitRateSliders: View {
    let labels: [String]
    let values: [Int]
    let onChange: ([Int]) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            // 深浅预览条：每项独立概率
            GeometryReader { proxy in
                HStack(spacing: 2) {
                    ForEach(Array(values.enumerated()), id: \.offset) { _, value in
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(MiuixTheme.primary.opacity(0.15 + 0.85 * Double(min(100, max(0, value))) / 100))
                    }
                }
            }
            .frame(height: 10)

            ForEach(Array(labels.enumerated()), id: \.offset) { index, label in
                HStack(spacing: 9) {
                    Text(label.isEmpty ? "选项\(index + 1)" : label)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(width: 136, alignment: .leading)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(MiuixTheme.ink)
                    MiuixSlider(
                        value: Binding(
                            get: { Double(values[index]) / 100.0 },
                            set: { fraction in
                                var next = values
                                next[index] = RatioSliderMath.roundToStep(fraction * 100)
                                onChange(next)
                            }
                        ),
                        in: 0...1,
                        tint: MiuixTheme.primary
                    )
                    Text("\(values[index])%")
                        .monospacedDigit()
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(MiuixTheme.primary)
                        .frame(width: 46, alignment: .trailing)
                }
            }
        }
    }
}

#Preview {
    VStack(spacing: 24) {
        RatioSliders(
            labels: ["微信端", "手机浏览器", "电脑网页端"],
            values: [33, 33, 34],
            locked: [1]
        ) { _ in }
        HitRateSliders(
            labels: ["选项A", "选项B", "选项C", "选项D"],
            values: [80, 40, 20, 0]
        ) { _ in }
    }
    .padding(24)
    .frame(width: 460)
    .background(MiuixTheme.background)
}
