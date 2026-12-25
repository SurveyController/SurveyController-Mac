// 对标官方 5.0 主窗口：左侧 任务/日志/设置/更多，任务页为 6 步向导。
// 外观移植 compose-miuix-ui/miuix 的色彩、圆角与交互反馈。

import SwiftUI

enum AppPage: String, Hashable, Identifiable, CaseIterable {
    case task = "工作台"
    case settings = "设置"
    case community = "社区"
    case logs = "日志"
    case about = "关于"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .task: return "square.grid.2x2"
        case .settings: return "slider.horizontal.3"
        case .community: return "bubble.left.and.bubble.right"
        case .logs: return "text.alignleft"
        case .about: return "info.circle"
        }
    }
}

struct MainWindow: View {
    @State private var model: AppModel
    @State private var selection: AppPage

    init(initialModel: AppModel? = nil, initialSelection: AppPage = .task) {
        _model = State(initialValue: initialModel ?? AppModel())
        _selection = State(initialValue: initialSelection)
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle()
                .fill(MiuixTheme.dividerLine)
                .frame(width: 1)
            Group {
                switch selection {
                case .task: WizardView(model: model)
                case .settings: SettingsScreen(model: model)
                case .community: CommunityScreen()
                case .logs: LogsScreen(model: model)
                case .about: AboutScreen(model: model)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(MiuixTheme.background)
        }
        .foregroundStyle(MiuixTheme.ink, MiuixTheme.muted)
        .tint(MiuixTheme.primary)
        .background(MiuixTheme.background)
        .toolbarBackground(MiuixTheme.background, for: .windowToolbar)
        .toolbarBackground(.visible, for: .windowToolbar)
        .navigationTitle("SurveyController")
        .frame(minWidth: 970, minHeight: 650)
        .overlay(alignment: .bottom) {
            if !model.toastMessage.isEmpty {
                toastView
                    .padding(.bottom, 20)
                    .transition(.move(edge: .bottom).combined(with: .opacity).combined(with: .scale(scale: 0.96, anchor: .bottom)))
            }
        }
        .animation(MiuixMotion.spring, value: model.toastMessage)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(spacing: 11) {
                MiuixMark(size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text("SurveyController")
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.9)
                        .foregroundStyle(MiuixTheme.ink)
                    Text("macOS 工作区")
                        .font(MiuixFont.caption)
                        .foregroundStyle(MiuixTheme.muted)
                }
            }
            .padding(.horizontal, 4)

            VStack(alignment: .leading, spacing: 5) {
                Text("导航")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(MiuixTheme.muted)
                    .padding(.horizontal, 10)
                    .padding(.bottom, 3)
                ForEach(AppPage.allCases) { page in
                    navigationItem(page)
                }
            }

            Spacer(minLength: 16)

            if model.isRunning {
                Button {
                    withAnimation(MiuixMotion.spring) { selection = .task }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "waveform.path")
                            .font(.system(size: 13, weight: .semibold))
                        Text(model.progress.phase == .paused ? "任务已暂停" : "任务运行中")
                            .font(.system(size: 13, weight: .semibold))
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .miuixButton(.tinted, size: .large)
                .help("回到运行控制台")
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("版本 \(AppVersion.version)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(MiuixTheme.muted)
                Text("为 macOS 原生打造")
                    .font(.system(size: 10))
                    .foregroundStyle(MiuixTheme.onSurfaceVariantActions)
            }
            .padding(.horizontal, 8)
        }
        .padding(.vertical, 22)
        .padding(.horizontal, 14)
        .frame(width: 222)
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .background(MiuixTheme.background)
    }

    private func navigationItem(_ page: AppPage) -> some View {
        let selected = page == selection
        return MiuixSelectableRow(selected: selected, action: {
            withAnimation(MiuixMotion.spring) { selection = page }
        }) {
            HStack(spacing: 10) {
                Image(systemName: page.systemImage)
                    .font(.system(size: 14, weight: selected ? .semibold : .medium))
                    .frame(width: 20)
                Text(page.rawValue)
                    .font(.system(size: 14, weight: selected ? .semibold : .medium))
                Spacer(minLength: 0)
                if page == .logs, !model.logs.isEmpty {
                    Text("\(model.logs.count)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(selected ? MiuixTheme.primary : MiuixTheme.muted)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(MiuixTheme.surface.opacity(selected ? 0.65 : 0.55), in: Capsule())
                }
            }
            .foregroundStyle(selected ? MiuixTheme.primary : MiuixTheme.onSurfaceSecondary)
            .padding(.vertical, 4)
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var toastView: some View {
        HStack(spacing: 10) {
            Image(systemName: toastIcon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(toastColor)
                .frame(width: 27, height: 27)
                .background(toastColor.opacity(0.14), in: Circle())
            Text(model.toastMessage)
                .font(MiuixFont.body)
                .foregroundStyle(MiuixTheme.ink)
                .lineLimit(2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(MiuixTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(MiuixTheme.dividerLine, lineWidth: 0.5)
                .allowsHitTesting(false)
        }
        .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
        .accessibilityElement(children: .combine)
    }

    private var toastIcon: String {
        if model.toastMessage.contains("成功") || model.toastMessage.contains("完成") { return "checkmark.circle.fill" }
        if model.toastMessage.contains("失败") || model.toastMessage.contains("错误") { return "xmark.circle.fill" }
        return "info.circle.fill"
    }

    private var toastColor: Color {
        if model.toastMessage.contains("成功") || model.toastMessage.contains("完成") { return MiuixTheme.success }
        if model.toastMessage.contains("失败") || model.toastMessage.contains("错误") { return MiuixTheme.danger }
        return MiuixTheme.primary
    }
}

#Preview {
    MainWindow()
}
