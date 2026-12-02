import SwiftUI

/// Displays a structured ActionPlan with Confirm & Run and optional Save as Shortcut actions.
struct ActionCardView: View {
    let plan: ActionPlan
    var onRun: (() -> Void)? = nil
    var onSave: (() -> Void)? = nil
    var statusText: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(plan.trigger.type.displayName, systemImage: plan.trigger.type.symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(GlassTheme.lavenderGlow)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(GlassTheme.violetGlow.opacity(0.22)))

                Spacer()

                if let engine = plan.engineLabel {
                    Text(engine)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(GlassTheme.textSecondary)
                }
            }

            ForEach(plan.steps) { step in
                HStack(alignment: .top, spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(GlassTheme.violetGlow.opacity(0.25))
                            .frame(width: 34, height: 34)
                        Image(systemName: step.action.symbol)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(step.action.displayTitle)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                        Text(stepDescription(step))
                            .font(.caption)
                            .foregroundStyle(GlassTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(step.iosFramework)
                            .font(.caption2)
                            .foregroundStyle(GlassTheme.textMuted)
                    }
                    Spacer()
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.06))
                )
            }

            if !plan.privacyNotes.isEmpty {
                ForEach(plan.privacyNotes, id: \.self) { note in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "hand.raised.fill")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.warning)
                        Text(note)
                            .font(.caption2)
                            .foregroundStyle(GlassTheme.warning)
                    }
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(GlassTheme.warning.opacity(0.12))
                    )
                }
            }

            if let statusText {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(GlassTheme.success)
                    Text(statusText)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(GlassTheme.success)
                }
            }

            if onRun != nil || onSave != nil {
                HStack(spacing: 10) {
                    if let onRun {
                        Button(action: onRun) {
                            Label(plan.requiresConfirmation ? "Confirm & Run" : "Run Now", systemImage: "play.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(GlassTheme.background)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(Capsule().fill(GlassTheme.accentGradient))
                        }
                        .buttonStyle(.plain)
                    }
                    if let onSave {
                        Button(action: onSave) {
                            Label("Save", systemImage: "bookmark.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 11)
                                .background(
                                    Capsule()
                                        .fill(Color.white.opacity(0.12))
                                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(16)
        .glassCard(cornerRadius: 22)
    }

    private func stepDescription(_ step: ActionStep) -> String {
        switch step.action {
        case .draftMessage:
            let who = step.parameters["recipient"] ?? "Contact"
            let body = step.parameters["body"] ?? ""
            return "To \(who): \"\(body)\""
        case .createReminder:
            let title = step.parameters["title"] ?? "Reminder"
            if let mins = step.parameters["due_in_minutes"], !mins.isEmpty {
                return "\(title) • in \(mins) min"
            }
            return title
        case .createNote:
            return step.parameters["body"] ?? "Quick note"
        case .openCameraCapture:
            return "Opens iOS Camera with explicit capture controls"
        case .customShortcut:
            return step.parameters["instruction"] ?? "Custom workflow"
        }
    }
}
