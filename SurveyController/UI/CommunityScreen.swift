// 对标 software/ui/pages/community.py + dialogs/contact.py（简化：文本反馈，无附件轮询）
// 社区页：QQ 群 / 联系开发者 / 参与贡献 / 开源许可。外观使用 Miuix 卡片与按钮。

import SwiftUI

struct CommunityScreen: View {
    private let columns = [GridItem(.adaptive(minimum: 480), spacing: 15)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                MiuixPageHeader(
                    title: "社区",
                    subtitle: "参与讨论、报告问题或为项目贡献代码。",
                    icon: "bubble.left.and.bubble.right"
                )

                LazyVGrid(columns: columns, spacing: 15) {
                    qqCard
                    contactCard
                    contributeCard
                    licenseCard
                }
            }
            .padding(28)
        }
    }

    // MARK: - QQ 群

    private var qqCard: some View {
        MiuixCard(
            title: "QQ 群交流",
            subtitle: "实时获取更新、反馈问题和交流使用经验",
            icon: "bubble.left.and.bubble.right.fill",
            minHeight: 250
        ) {
            VStack(alignment: .leading, spacing: 13) {
                HStack(alignment: .top, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("扫码加入 QQ 交流群，订阅最新的服务情况。")
                            .font(MiuixFont.callout)
                            .foregroundStyle(MiuixTheme.onSurfaceSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("群号 346131215")
                            .font(.system(size: 15, weight: .medium, design: .monospaced))
                            .foregroundStyle(MiuixTheme.ink)
                        HStack(spacing: 8) {
                            Button("拷贝群号") {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString("346131215", forType: .string)
                            }
                            .miuixButton(.secondary, size: .small)
                            Button("打开二维码") { Self.openQrImage() }
                                .miuixButton(.text, size: .small)
                        }
                    }
                    Spacer(minLength: 8)
                    if let qrImage = Self.qrImage {
                        Image(nsImage: qrImage)
                            .resizable()
                            .interpolation(.high)
                            .scaledToFit()
                            .frame(width: 132, height: 132)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(MiuixTheme.dividerLine.opacity(0.45), lineWidth: 0.5)
                                    .allowsHitTesting(false)
                            }
                    } else {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(MiuixTheme.secondaryVariant)
                            .frame(width: 132, height: 132)
                            .overlay {
                                Text("二维码")
                                    .font(MiuixFont.caption)
                                    .foregroundStyle(MiuixTheme.muted)
                            }
                    }
                }
            }
        }
    }

    static var qrImage: NSImage? {
        guard let url = Bundle.main.url(forResource: "community_qr", withExtension: "png") else { return nil }
        return NSImage(contentsOf: url)
    }

    static func openQrImage() {
        guard let url = Bundle.main.url(forResource: "community_qr", withExtension: "png") else { return }
        NSWorkspace.shared.open(url)
    }

    // MARK: - 联系开发者

    private var contactCard: some View {
        MiuixCard(
            title: "联系开发者",
            subtitle: "在 GitHub 报告问题或提出建议",
            icon: "questionmark.bubble",
            minHeight: 250
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Text("提供复现步骤、应用版本和必要的日志，能帮助我们更快定位问题。")
                    .font(MiuixFont.callout)
                    .foregroundStyle(MiuixTheme.onSurfaceSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let url = URL(string: AppVersion.issueFeedbackUrl) {
                    Button {
                        NSWorkspace.shared.open(url)
                    } label: {
                        Label("打开问题反馈", systemImage: "arrow.up.right.square")
                    }
                    .miuixButton(.secondary, size: .small)
                }
            }
        }
    }

    // MARK: - 参与贡献

    private var contributeCard: some View {
        MiuixCard(
            title: "参与贡献",
            subtitle: "开发、设计、测试与创意都欢迎",
            icon: "hand.raised",
            minHeight: 250
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Text("我们接受开发、设计、测试、提供创新性想法、反馈报错等任何贡献形式。相信我们可以一起把项目做得更好。")
                    .font(MiuixFont.callout)
                    .foregroundStyle(MiuixTheme.onSurfaceSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Button {
                        NSWorkspace.shared.open(URL(string: "https://github.com/SurveyController/SurveyController-Mac")!)
                    } label: {
                        Label("Mac 版", systemImage: "desktopcomputer")
                    }
                    .miuixButton(.secondary, size: .small)
                    Button {
                        NSWorkspace.shared.open(URL(string: "https://github.com/SurveyController/SurveyController")!)
                    } label: {
                        Label("Windows 版", systemImage: "macwindow.on.rectangle")
                    }
                    .miuixButton(.secondary, size: .small)
                    Button {
                        NSWorkspace.shared.open(URL(string: "https://github.com/shiaho777/SurveyController-Android")!)
                    } label: {
                        Label("Android 版", systemImage: "candybarphone")
                    }
                    .miuixButton(.secondary, size: .small)
                }
            }
        }
    }

    // MARK: - 开源许可

    private var licenseCard: some View {
        MiuixCard(
            title: "开源许可",
            subtitle: "自由使用、研究、修改与再分发",
            icon: "checkmark.seal",
            minHeight: 250
        ) {
            VStack(alignment: .leading, spacing: 11) {
                Text("GPL-3.0")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(MiuixTheme.ink)
                Text("分发程序或修改版本时，必须按 GPL-3.0 要求提供相应源代码，确保接收者获得使用、研究、修改和再分发的自由。")
                    .font(MiuixFont.callout)
                    .foregroundStyle(MiuixTheme.onSurfaceSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("查看协议") {
                    NSWorkspace.shared.open(URL(string: "https://github.com/SurveyController/SurveyController-Mac/blob/main/LICENSE")!)
                }
                .miuixButton(.secondary, size: .small)
            }
        }
    }
}
