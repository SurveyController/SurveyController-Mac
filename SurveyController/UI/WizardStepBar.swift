// Miuix 风格的分步导航条：步骤编号、完成标记与弹性选中指示器。

import SwiftUI

struct WizardStepBar: View {
    let current: AppModel.WizardStep
    let canSelect: (AppModel.WizardStep) -> Bool
    let onSelect: (AppModel.WizardStep) -> Void

    @Namespace private var selectionNamespace

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppModel.WizardStep.allCases) { step in
                let selected = step == current
                let complete = step.rawValue < current.rawValue
                let enabled = canSelect(step)

                Button {
                    withAnimation(MiuixMotion.spring) {
                        onSelect(step)
                    }
                } label: {
                    HStack(spacing: 7) {
                        ZStack {
                            Circle()
                                .fill(numberBackground(selected: selected, complete: complete))
                            if complete {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold))
                            } else {
                                Text(String(step.rawValue))
                                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            }
                        }
                        .frame(width: 24, height: 24)
                        .foregroundStyle(numberForeground(selected: selected, complete: complete))

                        Text(step.title)
                            .font(.system(size: 13, weight: selected ? .semibold : .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                    }
                    .foregroundStyle(selected ? MiuixTheme.onPrimary : complete ? MiuixTheme.primary : MiuixTheme.onSurfaceSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .padding(.horizontal, 4)
                    .background {
                        if selected {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(MiuixTheme.primary)
                                .matchedGeometryEffect(id: "miuixWizardStep", in: selectionNamespace)
                        }
                    }
                    .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .opacity(enabled ? 1 : 0.42)
                }
                .buttonStyle(.plain)
                .disabled(!enabled)
                .accessibilityLabel(step.title)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(5)
        .background(MiuixTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(MiuixTheme.dividerLine.opacity(0.55), lineWidth: 0.5)
                .allowsHitTesting(false)
        }
    }

    private func numberBackground(selected: Bool, complete: Bool) -> Color {
        if selected { return MiuixTheme.onPrimary.opacity(0.18) }
        if complete { return MiuixTheme.primaryContainer }
        return MiuixTheme.secondaryVariant
    }

    private func numberForeground(selected: Bool, complete: Bool) -> Color {
        if selected { return MiuixTheme.onPrimary }
        if complete { return MiuixTheme.primary }
        return MiuixTheme.onSurfaceSecondary
    }
}
