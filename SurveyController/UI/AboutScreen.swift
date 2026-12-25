// 对标 software/ui/pages/more/about.py + donate —— Miuix 风格品牌信息页。

import SwiftUI

struct AboutScreen: View {
    let model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MiuixPageHeader(title: "关于", subtitle: "版本、更新与项目资源", icon: "info.circle")
                header
                disclaimer
                linksSection
                licenseSection
            }
            .padding(28)
            .frame(maxWidth: 930, alignment: .leading)
        }
        .task {
            if case .idle = model.updateState {
                await model.checkForUpdates()
            }
        }
    }

    // MARK: - 头部

    private var header: some View {
        HStack(alignment: .center, spacing: 18) {
            MiuixMark(size: 64)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    Text("SurveyController for Mac")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(MiuixTheme.ink)
                    versionBadge
                }
                Text("一站式问卷自动化处理程序 macOS 端 · 跟进官方 v\(AppVersion.alignedOfficialVersion)")
                    .font(MiuixFont.callout)
                    .foregroundStyle(MiuixTheme.muted)
                HStack(spacing: 8) {
                    Button {
                        Task { await model.checkForUpdates() }
                    } label: {
                        switch model.updateState {
                        case .checking:
                            HStack(spacing: 6) {
                                MiuixSpinner(size: 12)
                                Text("正在检查")
                            }
                        case .latest:
                            Label("已是最新", systemImage: "checkmark.seal.fill")
                        case .outdated(let version, _):
                            Label("新版本 v\(version)", systemImage: "arrow.down.circle.fill")
                        case .failed:
                            Label("重试检查", systemImage: "arrow.clockwise")
                        case .idle:
                            Label("检查更新", systemImage: "sparkles")
                        }
                    }
                    .miuixButton(.secondary, size: .small)
                    .disabled(model.updateState == .checking)

                    if case .outdated(_, let url) = model.updateState {
                        Button {
                            model.openReleasePage(url)
                        } label: {
                            Label("前往下载", systemImage: "arrow.down.circle.fill")
                        }
                        .miuixButton(.primary, size: .small)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MiuixTheme.surface, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    @ViewBuilder
    private var versionBadge: some View {
        let text: (String, Color)? = {
            switch model.updateState {
            case .latest: return ("最新", MiuixTheme.success)
            case .outdated: return ("可更新", MiuixTheme.warning)
            default: return ("v\(AppVersion.version)", MiuixTheme.primary)
            }
        }()
        if let (label, color) = text {
            MiuixBadge(text: label, color: color)
        }
    }

    // MARK: - 免责声明

    private var disclaimer: some View {
        MiuixNotice(
            text: "本项目仅供 HTTP 接口自动化学习与测试使用。请确保拥有目标测试问卷的授权，严禁污染他人问卷数据！",
            systemImage: "exclamationmark.triangle.fill",
            tint: MiuixTheme.warning
        )
    }

    // MARK: - 链接

    private var linksSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("链接")
                .font(MiuixFont.section)
                .foregroundStyle(MiuixTheme.ink)
                .padding(.leading, 4)
            VStack(spacing: 8) {
                LinkRow(title: "GitHub 仓库", subtitle: "源码 · Issue · Release") {
                    GitHubIcon(size: 22)
                } action: {
                    NSWorkspace.shared.open(URL(string: "https://github.com/SurveyController/SurveyController-Mac")!)
                }
                LinkRow(title: "官方教程文档", subtitle: "surveydoc.hungrym0.com") {
                    DocsIcon(size: 22)
                } action: {
                    NSWorkspace.shared.open(URL(string: "https://surveydoc.hungrym0.com/")!)
                }
                LinkRow(title: "问题反馈", subtitle: "GitHub Issues 或应用内反馈表单") {
                    FeedbackIcon(size: 22)
                } action: {
                    NSWorkspace.shared.open(URL(string: AppVersion.issueFeedbackUrl)!)
                }
                LinkRow(title: "Windows 版", subtitle: "官方桌面端（原版）") {
                    WindowsIcon(size: 22)
                } action: {
                    NSWorkspace.shared.open(URL(string: "https://github.com/SurveyController/SurveyController")!)
                }
                LinkRow(title: "Android 版", subtitle: "shiaho777/SurveyController-Android") {
                    AndroidIcon(size: 22)
                } action: {
                    NSWorkspace.shared.open(URL(string: "https://github.com/shiaho777/SurveyController-Android")!)
                }
            }
        }
    }

    // MARK: - 许可

    private var licenseSection: some View {
        MiuixCard(
            title: "开源许可",
            subtitle: "分发程序或修改版本时，必须按 GPL-3.0 要求提供相应源代码",
            icon: "checkmark.seal.fill"
        ) {
            HStack(spacing: 12) {
                Text("GPL-3.0")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(MiuixTheme.ink)
                Spacer(minLength: 12)
                Button("查看协议") {
                    NSWorkspace.shared.open(URL(string: "https://github.com/SurveyController/SurveyController-Mac/blob/main/LICENSE")!)
                }
                .miuixButton(.secondary, size: .small)
            }
        }
    }
}

#Preview {
    AboutScreen(model: AppModel())
}
