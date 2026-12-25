// 对标官方 5.0 向导式主流程：问卷 → 答案 → 任务 → 网络 → 检查 → 运行。

import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct WizardView: View {
    @Bindable var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                if model.wizardStep != .survey {
                    MiuixPageHeader(title: model.wizardStep.workspaceTitle, subtitle: model.surveyTitle.isEmpty ? nil : model.surveyTitle)
                }
                WizardStepBar(current: model.wizardStep, canSelect: model.canSelectWizardStep,
                              onSelect: model.selectWizardStep)
            }
            .padding(.horizontal, 28)
            .padding(.top, 20)
            .padding(.bottom, 13)

            stepContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            if model.wizardStep != .survey {
                Rectangle().fill(MiuixTheme.border).frame(height: 1)
                navBar
                    .background(MiuixTheme.toolbar)
            }
        }
    }

    @ViewBuilder
    private var stepContent: some View {
        switch model.wizardStep {
        case .survey: SurveyStepView(model: model)
        case .answers: AnswerConfigEditor(model: model)
        case .task: TaskStepView(model: model)
        case .network: NetworkStepView(model: model)
        case .check: CheckStepView(model: model)
        case .run: RunStepView(model: model)
        }
    }

    private var navBar: some View {
        HStack(spacing: 10) {
            if model.wizardStep != .survey {
                Button {
                    model.previousStep()
                } label: {
                    Label("上一步", systemImage: "chevron.left")
                }
                .miuixButton(.secondary, size: .large)
                .keyboardShortcut("[", modifiers: .command)
                .help("上一步 ⌘[")
                .disabled(model.isRunning)
            }
            Spacer(minLength: 12)
            if model.wizardStep == .check {
                let passed = model.preflight.errors.isEmpty
                MiuixBadge(
                    text: passed ? "配置检查通过" : "有待修复的配置",
                    color: passed ? MiuixTheme.success : MiuixTheme.danger,
                    icon: passed ? "checkmark.circle.fill" : "exclamationmark.circle.fill"
                )
            }
            Spacer(minLength: 12)
            if model.wizardStep == .run {
                runControls
            } else if model.wizardStep != .survey {
                Button {
                    model.nextStep()
                } label: {
                    Label(model.wizardStep == .check ? "进入运行" : "下一步", systemImage: "chevron.right")
                }
                .miuixButton(.primary, size: .large)
                .keyboardShortcut("]", modifiers: .command)
                .help("下一步 ⌘]")
                .disabled(model.isRunning || !model.currentStepValid)
            }
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 15)
    }

    @ViewBuilder
    private var runControls: some View {
        if model.isRunning {
            if model.progress.awaitingProxyReuseConfirmation {
                Button {
                    model.confirmProxyReuse()
                } label: {
                    Label("允许复用并继续", systemImage: "play.fill")
                }
                .miuixButton(.primary, size: .large)
            } else if model.progress.phase == .paused {
                Button {
                    model.resumeRun()
                } label: {
                    Label("继续", systemImage: "play.fill")
                }
                .miuixButton(.primary, size: .large)
            } else {
                Button {
                    model.pauseRun()
                } label: {
                    Label("暂停", systemImage: "pause.fill")
                }
                .miuixButton(.secondary, size: .large)
            }
            Button("停止任务") { model.stopRun() }
                .miuixButton(.danger, size: .large)
        } else {
            Button {
                Task { await model.startRun() }
            } label: {
                Label("开始执行", systemImage: "play.fill")
            }
            .miuixButton(.primary, size: .large)
            .disabled(!model.canStart || !model.preflight.errors.isEmpty)
        }
    }
}

private extension AppModel.WizardStep {
    var workspaceTitle: String {
        switch self {
        case .survey: "问卷工作台"
        case .answers: "题目编辑器"
        case .task: "运行参数"
        case .network: "连接设置"
        case .check: "配置检查"
        case .run: "运行控制台"
        }
    }
}

// MARK: - 第 1 步：问卷

struct SurveyStepView: View {
    @Bindable var model: AppModel
    @FocusState private var linkFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                MiuixPageHeader(
                    title: "问卷工作台",
                    subtitle: "输入问卷链接，解析题目后即可编辑和离线试跑。",
                    icon: "list.bullet.clipboard"
                )
                if model.parsePhase == .failed {
                    MiuixNotice(
                        text: model.parseError,
                        systemImage: "exclamationmark.triangle.fill",
                        tint: MiuixTheme.danger
                    )
                }
                hero
                if model.parsePhase == .ready {
                    currentSurvey
                }
                HStack(spacing: 13) {
                    sourceButton("从二维码图片导入", detail: "读取图片里的问卷链接", icon: "qrcode", action: importQRImage)
                    sourceButton("导入配置", detail: "恢复已保存的 JSON 配置", icon: "tray.and.arrow.down", action: importConfig)
                        .keyboardShortcut("o", modifiers: .command)
                        .help("导入配置 ⌘O")
                }
                .disabled(model.isRunning)
            }
            .padding(.horizontal, 28)
            .padding(.top, 10)
            .padding(.bottom, 28)
            .frame(maxWidth: 1040)
        }
    }

    private var hero: some View {
        MiuixCard(
            title: "解析问卷",
            subtitle: "问卷星 · 腾讯问卷 · Credamo 见数",
            icon: "link"
        ) {
            HStack(spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: "link")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(MiuixTheme.muted)
                        .accessibilityHidden(true)
                    TextField("粘贴问卷链接", text: $model.surveyUrl)
                        .textFieldStyle(.plain)
                        .focused($linkFocused)
                        .onSubmit(openSurvey)
                        .font(MiuixFont.body)
                        .foregroundStyle(MiuixTheme.ink)
                        .disabled(model.isRunning)
                        .accessibilityLabel("问卷链接")
                    if let link = model.clipboardSurveyUrl, link != model.surveyUrl {
                        Button {
                            withAnimation(MiuixMotion.quickSpring) { model.surveyUrl = link }
                        } label: {
                            Image(systemName: "doc.on.clipboard")
                        }
                        .miuixIconButton(size: 26)
                        .help("粘贴剪贴板中的问卷链接")
                        .accessibilityLabel("粘贴问卷链接")
                    }
                }
                .padding(.horizontal, 12)
                .frame(height: 42)
                .miuixField(focused: linkFocused, radius: 12)

                Button(action: openSurvey) {
                    HStack(spacing: 8) {
                        if model.parsePhase == .parsing {
                            MiuixSpinner(size: 14, tint: MiuixTheme.onPrimary)
                        }
                        Text(model.parsePhase == .parsing ? "正在解析" : "解析问卷")
                        if model.parsePhase != .parsing {
                            Image(systemName: "arrow.right")
                                .font(.system(size: 11, weight: .semibold))
                        }
                    }
                    .frame(minWidth: 120)
                }
                .miuixButton(.primary, size: .large)
                .disabled(!canParse)
            }
        }
    }

    private var canParse: Bool {
        !model.isRunning && model.parsePhase != .parsing
            && !model.surveyUrl.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var currentSurvey: some View {
        MiuixCard(
            title: model.surveyTitle.isEmpty ? "已解析问卷" : model.surveyTitle,
            subtitle: "已解析 · \(model.runtimeConfig.questionsInfo.count) 题 · \(model.providerLabel)",
            icon: "checkmark.seal.fill"
        ) {
            HStack(spacing: 9) {
                Spacer(minLength: 0)
                if let url = URL(string: model.surveyUrl), url.scheme != nil {
                    Button("查看问卷") {
                        NSWorkspace.shared.open(url)
                    }
                    .miuixButton(.text, size: .small)
                }
                Button {
                    model.goToStep(.answers)
                } label: {
                    Label("继续编辑", systemImage: "square.and.pencil")
                }
                .miuixButton(.primary, size: .small)
            }
        }
    }

    private func sourceButton(_ title: String, detail: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(MiuixTheme.badgeInk)
                    .frame(width: 42, height: 42)
                    .background(MiuixTheme.badge, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(MiuixFont.bodyMedium)
                        .foregroundStyle(MiuixTheme.ink)
                    Text(detail)
                        .font(MiuixFont.caption)
                        .foregroundStyle(MiuixTheme.muted)
                }
                Spacer(minLength: 8)
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(MiuixTheme.primary)
                    .accessibilityHidden(true)
            }
        }
        .miuixTileButton()
    }

    private func openSurvey() {
        guard canParse else { return }
        Task { await model.parseSurvey() }
    }

    private func importQRImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            model.surveyUrl = try SurveyQRDecoder.surveyURL(from: url)
            Task { await model.parseSurvey() }
        } catch {
            model.showToast(error.localizedDescription)
        }
    }

    private func importConfig() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.directoryURL = AppModel.configDirectory
        if panel.runModal() == .OK, let url = panel.url {
            model.importConfig(from: url)
            if model.parsePhase == .ready {
                model.goToStep(.answers)
            }
        }
    }
}

// MARK: - 第 3 步：任务

struct TaskStepView: View {
    @Bindable var model: AppModel
    @State private var showPartialFill = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MiuixCard(title: "任务规模", subtitle: "设置本次任务的目标与并发", icon: "target") {
                    VStack(spacing: 4) {
                        MiuixStepper(
                            title: "目标份数",
                            value: $model.runtimeConfig.target,
                            in: 1...99999,
                            suffix: "份"
                        )
                        Rectangle().fill(MiuixTheme.dividerLine).frame(height: 1)
                        MiuixStepper(
                            title: "并发数",
                            value: $model.runtimeConfig.threads,
                            in: 1...RunEngine.maxThreads,
                            suffix: "线程"
                        )
                    }
                }

                MiuixCard(
                    title: "提交间隔",
                    subtitle: "同一并发的两次提交之间随机等待该区间内的时长",
                    icon: "timer"
                ) {
                    HStack(alignment: .bottom, spacing: 12) {
                        MiuixIntField("间隔下限（秒）", value: $model.runtimeConfig.submitInterval.0, width: 130)
                        Text("至")
                            .font(MiuixFont.caption)
                            .foregroundStyle(MiuixTheme.muted)
                            .padding(.bottom, 10)
                        MiuixIntField("间隔上限（秒）", value: $model.runtimeConfig.submitInterval.1, width: 130)
                        Spacer(minLength: 0)
                    }
                }

                MiuixCard(
                    title: "作答时长",
                    subtitle: "高斯分布采样，写入问卷后台的作答耗时；纯 HTTP 提交不会真实等待",
                    icon: "clock"
                ) {
                    HStack(alignment: .bottom, spacing: 12) {
                        MiuixIntField("时长下限（秒）", value: $model.runtimeConfig.answerDuration.0, width: 130)
                        Text("至")
                            .font(MiuixFont.caption)
                            .foregroundStyle(MiuixTheme.muted)
                            .padding(.bottom, 10)
                        MiuixIntField("时长上限（秒）", value: $model.runtimeConfig.answerDuration.1, width: 130)
                        Spacer(minLength: 0)
                    }
                }

                if model.surveyProvider == .wjx {
                    reverseFillCard
                }
                if model.surveyProvider == .credamo {
                    MiuixCard(
                        title: "作答日期",
                        subtitle: "YYYY-MM-DD HH:MM:SS，两个字段均可留空",
                        icon: "calendar"
                    ) {
                        HStack(alignment: .bottom, spacing: 12) {
                            MiuixTextField("开始时间", prompt: "开始时间", text: $model.runtimeConfig.answerDatetimeWindow.0)
                            MiuixTextField("结束时间", prompt: "结束时间", text: $model.runtimeConfig.answerDatetimeWindow.1)
                        }
                    }
                }

                MiuixCard(title: "信度计划", subtitle: "按同一维度的题目一致性优化答案分布", icon: "chart.line.uptrend.xyaxis") {
                    VStack(alignment: .leading, spacing: 10) {
                        Toggle("启用信度计划", isOn: $model.runtimeConfig.reliabilityModeEnabled)
                            .toggleStyle(.miuix)
                        MiuixDoubleField("目标 α", value: $model.runtimeConfig.psychoTargetAlpha, width: 110)
                    }
                }

                MiuixCard(title: "任务行为", icon: "switch.2") {
                    Toggle("连续失败 5 份自动停止", isOn: $model.runtimeConfig.failStopEnabled)
                        .toggleStyle(.miuix)
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 10)
            .frame(maxWidth: 960, alignment: .leading)
        }
    }

    private var reverseFillCard: some View {
        MiuixCard(
            title: "Excel 反填",
            subtitle: "完整覆盖的题目优先使用表格答案",
            icon: "tablecells"
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Toggle("启用 Excel 反填", isOn: $model.runtimeConfig.reverseFillEnabled)
                    .toggleStyle(.miuix)
                MiuixMenuPicker(
                    label: "导出格式",
                    options: [
                        MiuixSegmentOption(value: reverseFillFormatAuto, title: "自动识别"),
                        MiuixSegmentOption(value: reverseFillFormatWjxSequence, title: "选项序号"),
                        MiuixSegmentOption(value: reverseFillFormatWjxScore, title: "分值"),
                        MiuixSegmentOption(value: reverseFillFormatWjxText, title: "选项文本"),
                    ],
                    selection: $model.runtimeConfig.reverseFillFormat
                )
                HStack(spacing: 18) {
                    MiuixStepper(
                        title: "起始行",
                        value: $model.runtimeConfig.reverseFillStartRow,
                        in: 1...9999,
                        compact: true
                    )
                    MiuixStepper(
                        title: "反填并发",
                        value: $model.runtimeConfig.reverseFillThreads,
                        in: 1...RunEngine.maxThreads,
                        compact: true
                    )
                }
                Button("选择 Excel 文件…") { chooseReverseFillFile() }
                    .miuixButton(.secondary)
                if let spec = model.reverseFillSpec {
                    HStack(spacing: 8) {
                        MiuixBadge(
                            text: "\(spec.samples.count) 个可用样本",
                            color: MiuixTheme.success,
                            icon: "tablecells.fill"
                        )
                        Text("共 \(spec.totalRows) 行")
                            .font(MiuixFont.caption)
                            .foregroundStyle(MiuixTheme.muted)
                    }
                    let partial = spec.partiallyCovered
                    let full = spec.answerCounts.count - partial.count
                    Text("\(full) 题由 Excel 完整提供，\(partial.count) 题同时使用 Excel 和题目配置")
                        .font(MiuixFont.callout)
                        .foregroundStyle(MiuixTheme.onSurfaceSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if !partial.isEmpty {
                        MiuixDisclosure(title: "查看哪些题需要补填", isExpanded: $showPartialFill) {
                            VStack(alignment: .leading, spacing: 5) {
                                ForEach(partial, id: \.self) { number in
                                    let missing = spec.samples.count - (spec.answerCounts[number] ?? 0)
                                    Text("第 \(number) 题有 \(missing) 个样本使用题目配置")
                                        .font(MiuixFont.caption)
                                        .foregroundStyle(MiuixTheme.onSurfaceSecondary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                        }
                    }
                    if !spec.unmatched.isEmpty {
                        Text("未匹配的题号：\(spec.unmatched.map(String.init).joined(separator: "、"))")
                            .font(MiuixFont.caption)
                            .foregroundStyle(MiuixTheme.muted)
                    }
                    if !spec.invalidRows.isEmpty {
                        Text("无法使用的行：\(spec.invalidRows.prefix(20).map(String.init).joined(separator: "、"))")
                            .font(MiuixFont.caption)
                            .foregroundStyle(MiuixTheme.muted)
                    }
                    ForEach(spec.samples.prefix(5), id: \.row) { sample in
                        Text("第 \(sample.row) 行 · \(sample.answers.count) 道题")
                            .font(MiuixFont.caption)
                            .foregroundStyle(MiuixTheme.muted)
                    }
                }
            }
        }
        .onChange(of: model.runtimeConfig.reverseFillFormat) { Task { await model.reloadReverseFill() } }
        .onChange(of: model.runtimeConfig.reverseFillStartRow) { Task { await model.reloadReverseFill() } }
    }

    private func chooseReverseFillFile() {
        let panel = NSOpenPanel()
        if let type = UTType(filenameExtension: "xlsx") { panel.allowedContentTypes = [type] }
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        Task { await model.loadReverseFill(from: url) }
    }
}

// MARK: - 第 4 步：网络

struct NetworkStepView: View {
    @Bindable var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MiuixCard(
                    title: "随机 IP",
                    subtitle: "通过地区代理降低重复请求特征；按需启用",
                    icon: "network"
                ) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            Toggle("启用随机 IP（地区代理）", isOn: $model.runtimeConfig.randomIpEnabled)
                                .toggleStyle(.miuix)
                                .disabled(model.isRunning)
                            Spacer(minLength: 8)
                            if model.quotaLoading {
                                MiuixSpinner(size: 16)
                            } else if model.quotaKnown {
                                MiuixBadge(
                                    text: "剩余额度 \(model.quotaRemaining.formatted())",
                                    color: model.quotaRemaining > 0 ? MiuixTheme.success : MiuixTheme.danger
                                )
                            }
                        }

                        Toggle("复用已成功使用的代理前暂停确认", isOn: $model.runtimeConfig.stopOnProxyReuse)
                            .toggleStyle(.miuix)
                            .disabled(model.isRunning || !model.runtimeConfig.randomIpEnabled)
                            .help("按代理主机和端口判断。触发时暂停后续提交，已发出的请求仍会完成。")

                        Text("代理来源")
                            .font(MiuixFont.captionMedium)
                            .foregroundStyle(MiuixTheme.muted)
                        MiuixRadioGroup(
                            options: [
                                MiuixSegmentOption(value: proxySourceDefault, title: "官方默认源"),
                                MiuixSegmentOption(value: proxySourceBenefit, title: "限时福利源"),
                                MiuixSegmentOption(value: proxySourceCustom, title: "自定义 API"),
                            ],
                            selection: $model.runtimeConfig.proxySource
                        )
                        .disabled(model.isRunning)

                        if model.runtimeConfig.proxySource == proxySourceCustom {
                            MiuixTextField(
                                "自定义代理 API 地址",
                                prompt: "返回代理 IP 列表的接口",
                                text: $model.runtimeConfig.customProxyApi
                            )
                            .disabled(model.isRunning)
                        }

                        if model.runtimeConfig.proxySource != proxySourceCustom {
                            areaPicker
                        }

                        Rectangle().fill(MiuixTheme.dividerLine).frame(height: 1)

                        HStack(spacing: 10) {
                            Button("激活 / 领取") { Task { await model.activateTrial() } }
                                .miuixButton(.secondary)
                                .disabled(model.quotaLoading || model.isRunning)
                            Button("刷新额度") { Task { await model.syncQuotaFromServer() } }
                                .miuixButton(.secondary)
                                .disabled(model.quotaLoading)
                            Spacer(minLength: 0)
                        }
                        HStack(alignment: .bottom, spacing: 10) {
                            MiuixSecureField(prompt: "卡密", text: $model.redeemCardCode)
                                .disabled(model.quotaLoading || model.isRunning)
                                .frame(maxWidth: 220)
                            Button("兑换") { Task { await model.redeemCard() } }
                                .miuixButton(.primary)
                                .disabled(model.quotaLoading || model.isRunning)
                            Spacer(minLength: 0)
                        }
                    }
                }

                MiuixCard(title: "随机 User-Agent", icon: "safari") {
                    VStack(alignment: .leading, spacing: 10) {
                        Toggle("启用随机 UA", isOn: $model.runtimeConfig.randomUaEnabled)
                            .toggleStyle(.miuix)
                            .disabled(model.isRunning)
                        if model.runtimeConfig.randomUaEnabled {
                            RatioSliders(
                                labels: ["微信端", "手机浏览器", "电脑网页端"],
                                values: RatioSliderMath.normalizeTo100([
                                    model.runtimeConfig.randomUaRatios["wechat"] ?? 0,
                                    model.runtimeConfig.randomUaRatios["mobile"] ?? 0,
                                    model.runtimeConfig.randomUaRatios["pc"] ?? 0,
                                ]),
                                onChange: { values in
                                    model.runtimeConfig.randomUaRatios["wechat"] = values.count > 0 ? values[0] : 0
                                    model.runtimeConfig.randomUaRatios["mobile"] = values.count > 1 ? values[1] : 0
                                    model.runtimeConfig.randomUaRatios["pc"] = values.count > 2 ? values[2] : 0
                                }
                            )
                            Text("微信 \(model.runtimeConfig.randomUaRatios["wechat"] ?? 0)% · 手机 \(model.runtimeConfig.randomUaRatios["mobile"] ?? 0)% · 电脑 \(model.runtimeConfig.randomUaRatios["pc"] ?? 0)%（总和恒 100%）")
                                .font(MiuixFont.caption)
                                .foregroundStyle(MiuixTheme.muted)
                        }
                    }
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 10)
            .frame(maxWidth: 960, alignment: .leading)
        }
        .task { await model.syncQuotaFromServer(silent: true) }
    }

    private var areaPicker: some View {
        let config = model.runtimeConfig
        let code = AreaService.normalizeAreaCode(config.proxyAreaCode)
        let province = AreaService.province(containing: code)
        var provinceOptions: [MiuixSegmentOption<String?>] = [
            MiuixSegmentOption(value: nil, title: "不限制"),
        ]
        provinceOptions.append(contentsOf: AreaService.provinces().map {
            MiuixSegmentOption(value: Optional($0.code), title: $0.name)
        })
        if province == nil, !code.isEmpty {
            provinceOptions.append(MiuixSegmentOption(value: Optional(code), title: "地区码 \(code)"))
        }

        return VStack(alignment: .leading, spacing: 10) {
            Text("代理地区")
                .font(MiuixFont.captionMedium)
                .foregroundStyle(MiuixTheme.muted)
            HStack(spacing: 12) {
                MiuixMenuPicker(
                    label: "省份",
                    options: provinceOptions,
                    selection: $model.runtimeConfig.proxyProvinceCode
                )
                .frame(width: 194)
                .disabled(model.isRunning)

                if let province {
                    MiuixMenuPicker(
                        label: "城市",
                        options: [MiuixSegmentOption(value: Optional(province.code), title: "全省")] + province.cities.filter { $0.code != province.code }.map {
                            MiuixSegmentOption(value: Optional($0.code), title: $0.name)
                        },
                        selection: $model.runtimeConfig.proxyAreaCode
                    )
                    .frame(width: 194)
                    .disabled(model.isRunning)
                }
            }
            Text("当前：\(AreaService.describe(areaCode: code))\(code.isEmpty ? "" : "（\(code)） · 优质 IP 池")")
                .font(MiuixFont.caption)
                .foregroundStyle(MiuixTheme.muted)
        }
    }
}

// MARK: - 第 5 步：检查

struct CheckStepView: View {
    let model: AppModel
    @State private var showingRehearsal = false

    var body: some View {
        let report = model.preflight
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MiuixCard(
                    title: "离线试跑",
                    subtitle: "在本机预览最多 20 份答案和选项分布，零提交。",
                    icon: "checklist"
                ) {
                    HStack {
                        Text("使用当前配置生成样例，不会联网提交")
                            .font(MiuixFont.callout)
                            .foregroundStyle(MiuixTheme.muted)
                        Spacer(minLength: 12)
                        Button {
                            showingRehearsal = true
                        } label: {
                            Label("离线试跑", systemImage: "play.circle")
                        }
                        .miuixButton(model.canStart ? .primary : .secondary, size: .large)
                        .disabled(!model.canStart)
                    }
                }

                MiuixCard(title: "配置摘要", icon: "checkmark.seal") {
                    VStack(alignment: .leading, spacing: 9) {
                        ForEach(Array(report.summary.enumerated()), id: \.offset) { _, line in
                            Label(line, systemImage: "checkmark.circle")
                                .font(MiuixFont.callout)
                                .foregroundStyle(MiuixTheme.onSurfaceSecondary)
                        }
                    }
                }

                if !report.errors.isEmpty {
                    MiuixCard(title: "必须解决", icon: "exclamationmark.triangle.fill") {
                        VStack(alignment: .leading, spacing: 7) {
                            ForEach(Array(report.errors.enumerated()), id: \.offset) { _, line in
                                if let number = report.questionTargets[line] {
                                    Button {
                                        model.editQuestion(number)
                                    } label: {
                                        HStack(alignment: .top, spacing: 8) {
                                            Image(systemName: "arrow.right.circle")
                                            Text(line)
                                                .multilineTextAlignment(.leading)
                                                .fixedSize(horizontal: false, vertical: true)
                                            Spacer(minLength: 0)
                                        }
                                        .foregroundStyle(MiuixTheme.primary)
                                    }
                                    .miuixButton(.text, size: .small)
                                } else {
                                    Label(line, systemImage: "xmark.octagon.fill")
                                        .font(MiuixFont.callout)
                                        .foregroundStyle(MiuixTheme.danger)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                    }
                }

                if !report.warnings.isEmpty {
                    MiuixCard(title: "建议检查", icon: "exclamationmark.triangle") {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(Array(report.warnings.enumerated()), id: \.offset) { _, line in
                                Label(line, systemImage: "exclamationmark.triangle")
                                    .font(MiuixFont.callout)
                                    .foregroundStyle(MiuixTheme.warning)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }

                HStack(spacing: 10) {
                    Button {
                        exportConfig()
                    } label: {
                        Label("导出配置", systemImage: "square.and.arrow.up")
                    }
                    .miuixButton(.secondary)
                    .keyboardShortcut("s", modifiers: .command)
                    .help("导出配置 ⌘S")
                    Spacer(minLength: 0)
                    Text("导出后可跨设备迁移配置")
                        .font(MiuixFont.caption)
                        .foregroundStyle(MiuixTheme.muted)
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 10)
            .frame(maxWidth: 960, alignment: .leading)
        }
        .sheet(isPresented: $showingRehearsal) {
            OfflineRehearsalView(model: model)
        }
    }

    private func exportConfig() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = model.surveyTitle.isEmpty ? "wjx_config.json" : "\(model.surveyTitle).json"
        panel.directoryURL = AppModel.configDirectory
        if panel.runModal() == .OK, let url = panel.url {
            model.exportConfig(to: url)
        }
    }
}

// MARK: - 第 6 步：运行

struct RunStepView: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            MiuixCard(title: phaseTitle, subtitle: "实时任务进度", icon: "waveform.path") {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("\(model.progress.successCount) / \(model.progress.target)")
                            .font(MiuixFont.numeric)
                            .foregroundStyle(MiuixTheme.ink)
                            .contentTransition(.numericText())
                        Spacer(minLength: 8)
                        if model.progress.target > 0, model.progress.successCount >= model.progress.target {
                            MiuixBadge(text: "目标已达成", color: MiuixTheme.success, icon: "checkmark.seal.fill")
                        } else if model.isRunning {
                            MiuixBadge(text: model.progress.phase == .paused ? "已暂停" : "运行中",
                                       color: model.progress.phase == .paused ? MiuixTheme.warning : MiuixTheme.primary)
                        }
                    }
                    MiuixProgressBar(
                        progress: Double(model.progress.successCount) / Double(max(1, model.progress.target)),
                        tint: model.progress.successCount >= model.progress.target && model.progress.target > 0
                            ? MiuixTheme.success : MiuixTheme.primary,
                        height: 10
                    )
                    .accessibilityLabel("完成进度")
                    .accessibilityValue("\(model.progress.successCount) 份，共 \(model.progress.target) 份")
                }
            }

            HStack(spacing: 9) {
                MiuixMetric(title: "成功", value: String(model.progress.successCount), icon: "checkmark.circle",
                            color: MiuixTheme.success)
                MiuixMetric(title: "失败", value: String(model.progress.failCount), icon: "xmark.circle",
                            color: model.progress.failCount > 0 ? MiuixTheme.danger : MiuixTheme.ink)
                MiuixMetric(title: "剩余", value: String(max(0, model.progress.target - model.progress.successCount)),
                            icon: "hourglass", color: MiuixTheme.ink)
            }

            if model.progress.awaitingProxyReuseConfirmation {
                MiuixNotice(
                    text: "下一份将复用本次任务已成功使用的代理。可以允许本次任务继续复用，也可以停止。",
                    systemImage: "pause.circle.fill",
                    tint: MiuixTheme.warning,
                    title: "等待确认"
                )
            }

            if !model.progress.failureReasons.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(model.progress.failureReasons.sorted(by: { $0.value > $1.value }).prefix(3), id: \.key) { reason, count in
                            MiuixBadge(text: "\(reason) × \(count)", color: MiuixTheme.danger)
                        }
                    }
                }
            }

            if !model.progress.slots.isEmpty, model.isRunning {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(model.progress.slots) { slot in
                            VStack(alignment: .leading, spacing: 3) {
                                Text(slot.status)
                                    .font(MiuixFont.captionMedium)
                                    .foregroundStyle(MiuixTheme.ink)
                                Text("\(slot.success) 成功 · \(slot.fail) 失败")
                                    .font(.system(size: 11, weight: .regular, design: .monospaced))
                                    .foregroundStyle(MiuixTheme.muted)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 9)
                            .background(MiuixTheme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                }
            }

            LogsScreen(model: model, embedded: true)
                .frame(minHeight: 120)
        }
        .padding(.horizontal, 28)
        .padding(.top, 8)
        .padding(.bottom, 16)
    }

    private var phaseTitle: String {
        if model.progress.phase == .paused { return "已暂停" }
        if model.isRunning { return "任务运行中" }
        if model.progress.target > 0 && model.progress.successCount >= model.progress.target { return "已达成目标" }
        return "任务进度"
    }
}
