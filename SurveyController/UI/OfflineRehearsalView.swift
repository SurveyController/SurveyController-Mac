import SwiftUI

struct OfflineRehearsalView: View {
    let model: AppModel

    @Environment(\.dismiss) private var dismiss
    @State private var seedText = String(OfflineRehearsal.defaultSeed)
    @State private var report: OfflineRehearsal.Report?
    @State private var issue: OfflineRehearsal.Issue?
    @State private var task: Task<Void, Never>?
    @State private var sampleIndex = 0
    @State private var showDistribution = false

    init(model: AppModel, initialReport: OfflineRehearsal.Report? = nil, initialShowDistribution: Bool = false) {
        self.model = model
        _report = State(initialValue: initialReport)
        _seedText = State(initialValue: String(initialReport?.seed ?? OfflineRehearsal.defaultSeed))
        _showDistribution = State(initialValue: initialShowDistribution)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .center, spacing: 12) {
                MiuixPageHeader(
                    title: "离线试跑",
                    subtitle: "本地预览最多 20 份样例，AI 填空以占位文本展示。",
                    icon: "checklist"
                )
                Button("关闭") { dismiss() }
                    .miuixButton(.secondary)
                    .keyboardShortcut(.cancelAction)
            }

            MiuixCard(title: "生成样例", subtitle: "同一随机种子可复现相同结果", icon: "dice") {
                HStack(alignment: .bottom, spacing: 12) {
                    MiuixTextField("随机种子", prompt: "输入整数", text: $seedText)
                        .frame(width: 170)
                        .onSubmit(generate)
                    Button(action: generate) {
                        HStack(spacing: 7) {
                            if task != nil { MiuixSpinner(size: 14, tint: MiuixTheme.onPrimary) }
                            Text(report == nil ? "生成样例" : "重新生成")
                        }
                    }
                    .miuixButton(.primary)
                    .disabled(Int(seedText) == nil || task != nil)
                    Spacer(minLength: 8)
                    if let report {
                        MiuixBadge(
                            text: "\(report.samples.count) 份样例 · 种子 \(report.seed)",
                            color: MiuixTheme.primary,
                            icon: "checkmark.seal.fill"
                        )
                    }
                }
            }

            if let issue {
                HStack(alignment: .center, spacing: 10) {
                    MiuixNotice(
                        text: issue.message,
                        systemImage: "exclamationmark.triangle.fill",
                        tint: MiuixTheme.danger
                    )
                    if let question = issue.questionNumber {
                        Button("编辑第 \(question) 题") { edit(question) }
                            .miuixButton(.secondary, size: .small)
                    }
                }
            }

            if let report {
                MiuixSegmentedControl(
                    selection: $showDistribution,
                    options: [
                        MiuixSegmentOption(value: false, title: "逐份样例"),
                        MiuixSegmentOption(value: true, title: "选项分布"),
                    ]
                )
                .frame(width: 300)

                Group {
                    if showDistribution {
                        distributionList(report)
                    } else {
                        sampleList(report)
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
                .animation(MiuixMotion.standard, value: showDistribution)
            } else {
                Spacer(minLength: 0)
            }
        }
        .padding(24)
        .background(MiuixTheme.background)
        .tint(MiuixTheme.primary)
        .frame(minWidth: 620, idealWidth: 720, minHeight: 520, idealHeight: 620)
        .onDisappear { task?.cancel() }
    }

    private func sampleList(_ report: OfflineRehearsal.Report) -> some View {
        let sample = report.samples[sampleIndex]
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Button { sampleIndex = max(0, sampleIndex - 1) } label: {
                    Image(systemName: "chevron.left")
                }
                .miuixIconButton(size: 28)
                .disabled(sampleIndex <= 0)
                .accessibilityLabel("上一份样例")

                MiuixMenuPicker(
                    options: report.samples.map { sample in
                        MiuixSegmentOption(
                            value: sample.id - 1,
                            title: sample.sourceRow.map { "样例 \(sample.id) · 表格第 \($0) 行" } ?? "样例 \(sample.id)"
                        )
                    },
                    selection: $sampleIndex
                )
                .frame(width: 260)

                Button { sampleIndex = min(report.samples.count - 1, sampleIndex + 1) } label: {
                    Image(systemName: "chevron.right")
                }
                .miuixIconButton(size: 28)
                .disabled(sampleIndex >= report.samples.count - 1)
                .accessibilityLabel("下一份样例")

                Spacer(minLength: 8)
                Text("样例 \(sample.id) / \(report.samples.count)")
                    .font(MiuixFont.caption)
                    .foregroundStyle(MiuixTheme.muted)
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    ForEach(sample.questions) { question in
                        VStack(alignment: .leading, spacing: 5) {
                            questionButton(question.id, title: question.title)
                            Text(question.answer)
                                .font(MiuixFont.body)
                                .foregroundStyle(question.answered ? MiuixTheme.ink : MiuixTheme.muted)
                                .textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                            ForEach(question.details, id: \.self) { detail in
                                Text(detail)
                                    .font(MiuixFont.caption)
                                    .foregroundStyle(MiuixTheme.muted)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(MiuixTheme.surface, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func distributionList(_ report: OfflineRehearsal.Report) -> some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 8) {
                ForEach(report.distributions) { question in
                    VStack(alignment: .leading, spacing: 7) {
                        questionButton(question.id, title: question.title)
                        Text("\(question.answeredCount)/\(report.samples.count) 份样例作答")
                            .font(MiuixFont.caption)
                            .foregroundStyle(MiuixTheme.muted)
                        ForEach(question.counts.keys.sorted(), id: \.self) { option in
                            let count = question.counts[option, default: 0]
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(option)
                                        .font(MiuixFont.caption)
                                        .lineLimit(1)
                                    Spacer(minLength: 8)
                                    Text("\(count) 份")
                                        .font(MiuixFont.caption)
                                        .monospacedDigit()
                                        .foregroundStyle(MiuixTheme.muted)
                                }
                                MiuixProgressBar(
                                    progress: Double(count) / Double(max(1, question.answeredCount)),
                                    height: 5
                                )
                            }
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(MiuixTheme.surface, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func questionButton(_ number: Int, title: String) -> some View {
        Button {
            edit(number)
        } label: {
            HStack(alignment: .top, spacing: 4) {
                Text("第 \(number) 题")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(MiuixTheme.primary)
                Text("· \(title)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(MiuixTheme.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .miuixButton(.text, size: .small)
        .help("编辑第 \(number) 题")
    }

    private func edit(_ number: Int) {
        model.editQuestion(number)
        dismiss()
    }

    private func generate() {
        guard let seed = Int(seedText), task == nil else { return }
        report = nil
        issue = nil
        task = Task {
            defer { task = nil }
            do {
                let result = try await model.rehearse(seed: seed)
                try Task.checkCancellation()
                sampleIndex = 0
                report = result
            } catch is CancellationError {
                return
            } catch {
                issue = error as? OfflineRehearsal.Issue
                    ?? OfflineRehearsal.Issue(questionNumber: nil, message: error.localizedDescription)
            }
        }
    }
}
