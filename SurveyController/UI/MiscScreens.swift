import SwiftUI

struct LogsScreen: View {
    let model: AppModel
    var embedded = false

    @State private var autoScroll = true
    @State private var search = ""
    @FocusState private var searchFocused: Bool

    var body: some View {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let lines = model.logs.enumerated().filter { query.isEmpty || $0.element.localizedCaseInsensitiveContains(query) }

        VStack(alignment: .leading, spacing: 12) {
            if !embedded {
                MiuixPageHeader(
                    title: "运行日志",
                    subtitle: "查看任务记录，搜索并复制所需内容。",
                    icon: "text.alignleft"
                )
            }
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    if embedded {
                        Text("运行日志")
                            .font(MiuixFont.section)
                            .foregroundStyle(MiuixTheme.ink)
                    }
                    MiuixBadge(text: "\(lines.count) 行", color: MiuixTheme.primary)
                    Spacer(minLength: 8)
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(MiuixTheme.muted)
                            .accessibilityHidden(true)
                        TextField("搜索日志", text: $search)
                            .textFieldStyle(.plain)
                            .focused($searchFocused)
                            .font(MiuixFont.caption)
                            .foregroundStyle(MiuixTheme.ink)
                    }
                    .padding(.horizontal, 9)
                    .frame(maxWidth: 200, minHeight: 30)
                    .miuixField(focused: searchFocused, radius: 11)
                    Toggle("自动滚动", isOn: $autoScroll)
                        .toggleStyle(.miuix)
                        .fixedSize()
                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(model.logs.joined(separator: "\n"), forType: .string)
                        model.showToast("日志已复制到剪贴板")
                    } label: {
                        Label("复制", systemImage: "doc.on.doc")
                    }
                    .miuixButton(.secondary, size: .small)
                    .disabled(model.logs.isEmpty)
                    Button("清空") {
                        withAnimation(MiuixMotion.standard) { model.logs.removeAll() }
                    }
                    .miuixButton(.secondary, size: .small)
                    .disabled(model.logs.isEmpty)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                Rectangle().fill(MiuixTheme.dividerLine).frame(height: 1)

                if lines.isEmpty {
                    MiuixEmptyState(
                        title: query.isEmpty ? "暂无日志" : "没有匹配的日志",
                        systemImage: query.isEmpty ? "text.alignleft" : "magnifyingglass",
                        message: query.isEmpty ? "运行任务后日志会显示在这里" : "试试别的关键词"
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 0) {
                                ForEach(lines, id: \.offset) { index, line in
                                    HStack(alignment: .top, spacing: 9) {
                                        Circle()
                                            .fill(lineColor(line))
                                            .frame(width: 6, height: 6)
                                            .padding(.top, 5)
                                            .accessibilityHidden(true)
                                        Text(line)
                                            .font(.system(size: 12, design: .monospaced))
                                            .foregroundStyle(MiuixTheme.onSurfaceSecondary)
                                            .textSelection(.enabled)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 7)
                                    .background(index.isMultiple(of: 2) ? MiuixTheme.surfaceContainer.opacity(0.82) : Color.clear)
                                    .id(index)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .onChange(of: model.logs.count) {
                            if autoScroll, let last = lines.last?.offset {
                                withAnimation(MiuixMotion.standard) {
                                    proxy.scrollTo(last, anchor: .bottom)
                                }
                            }
                        }
                    }
                }
            }
            .background(MiuixTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .padding(embedded ? 0 : 28)
        .frame(maxWidth: embedded ? .infinity : 980, alignment: .leading)
    }

    private func lineColor(_ line: String) -> Color {
        if line.contains("失败") || line.contains("错误") { return MiuixTheme.danger }
        if line.contains("成功") { return MiuixTheme.success }
        if line.contains("警告") || line.contains("风控") { return MiuixTheme.warning }
        return MiuixTheme.muted
    }
}

struct SettingsScreen: View {
    @Bindable var model: AppModel
    @State private var archivedLogs: [URL] = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MiuixPageHeader(
                    title: "设置",
                    subtitle: "管理通知、自定义 AI 和本机文件。",
                    icon: "slider.horizontal.3"
                )

                MiuixCard(title: "通知", subtitle: "任务结束后的系统反馈", icon: "bell") {
                    Toggle("任务完成后发送系统通知", isOn: Binding(
                        get: { model.shouldNotifyTaskResult },
                        set: { model.shouldNotifyTaskResult = $0 }
                    ))
                    .toggleStyle(.miuix)
                }

                MiuixCard(title: "自定义 AI", subtitle: "密钥存入 macOS 钥匙串，导出配置时默认省略。", icon: "sparkles") {
                    VStack(alignment: .leading, spacing: 12) {
                        MiuixTextField("服务地址", prompt: "API Base URL", text: $model.aiSettings.baseURL)
                        MiuixSecureField("API 密钥", prompt: "API Key", text: $model.aiSettings.apiKey)
                        MiuixTextField("模型", prompt: "模型名称", text: $model.aiSettings.model)
                        MiuixMenuPicker(
                            label: "接口协议",
                            options: [
                                MiuixSegmentOption(value: "auto", title: "自动"),
                                MiuixSegmentOption(value: "chat_completions", title: "Chat Completions"),
                                MiuixSegmentOption(value: "responses", title: "Responses"),
                            ],
                            selection: $model.aiSettings.protocolName
                        )
                        MiuixTextField("系统提示词", prompt: "可选", text: $model.aiSettings.systemPrompt)
                        HStack(spacing: 10) {
                            Spacer(minLength: 0)
                            Button(action: model.saveAISettings) {
                                Label("保存 AI 设置", systemImage: "checkmark")
                            }
                            .miuixButton(.primary)
                        }
                    }
                }

                MiuixCard(title: "配置文件", icon: "folder") {
                    HStack(alignment: .top, spacing: 12) {
                        Text(AppModel.configDirectory.path)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(MiuixTheme.muted)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 12)
                        Button("在 Finder 中打开") { NSWorkspace.shared.open(AppModel.configDirectory) }
                            .miuixButton(.secondary, size: .small)
                    }
                }

                MiuixCard(
                    title: "运行日志存档",
                    subtitle: "每次运行自动存档，保留最近 10 份",
                    icon: "archivebox"
                ) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("已归档 \(archivedLogs.count) 份")
                                .font(MiuixFont.caption)
                                .foregroundStyle(MiuixTheme.muted)
                            Spacer(minLength: 8)
                            Button("打开日志目录") { NSWorkspace.shared.open(AppModel.logsDirectory) }
                                .miuixButton(.secondary, size: .small)
                        }
                        if archivedLogs.isEmpty {
                            Text("暂无存档日志")
                                .font(MiuixFont.callout)
                                .foregroundStyle(MiuixTheme.muted)
                                .padding(.vertical, 4)
                        } else {
                            ForEach(archivedLogs, id: \.self) { url in
                                Button {
                                    NSWorkspace.shared.open(url)
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: "doc.text")
                                            .font(.system(size: 12))
                                        Text(url.lastPathComponent)
                                            .lineLimit(1)
                                            .truncationMode(.middle)
                                        Spacer(minLength: 0)
                                    }
                                }
                                .miuixButton(.text, size: .small)
                            }
                        }
                    }
                }
            }
            .padding(28)
            .frame(maxWidth: 930, alignment: .leading)
        }
        .onAppear { archivedLogs = Self.loadLogs() }
    }

    static func loadLogs() -> [URL] {
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(at: AppModel.logsDirectory, includingPropertiesForKeys: nil) else {
            return []
        }
        return files.filter { $0.pathExtension == "log" }.sorted { $0.lastPathComponent > $1.lastPathComponent }
    }
}
