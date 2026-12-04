import SwiftUI

/// Displays a structured ActionPlan with bordered step rows, clear badges, and high-contrast Confirm & Run / Save actions.
struct ActionCardView: View {
    let plan: ActionPlan
    var onRun: (() -> Void)? = nil
    var onSave: (() -> Void)? = nil
    var isSaved: Bool = false
    var statusText: String? = nil
    @EnvironmentObject private var store: AppStore

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Card Header: Trigger pill + step count + engine badge
            HStack(spacing: 8) {
                Label(plan.trigger.type.displayName, systemImage: plan.trigger.type.symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(GlassTheme.lavenderGlow)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule()
                            .fill(GlassTheme.violetGlow.opacity(0.24))
                            .overlay(Capsule().strokeBorder(GlassTheme.lavenderGlow.opacity(0.35), lineWidth: 1))
                    )

                Text("\(plan.steps.count) \(plan.steps.count == 1 ? "step" : "steps")")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(GlassTheme.textSecondary)

                Spacer()

                if let engine = plan.engineLabel {
                    Text(engine)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(GlassTheme.textSecondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(GlassTheme.innerSurface)
                                .overlay(Capsule().strokeBorder(GlassTheme.innerBorder, lineWidth: 1))
                        )
                }
            }

            Divider()
                .overlay(Color.white.opacity(0.10))

            // Step Rows
            VStack(spacing: 10) {
                ForEach(plan.steps) { step in
                    HStack(alignment: .top, spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(GlassTheme.violetGlow.opacity(0.26))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(GlassTheme.lavenderGlow.opacity(0.35), lineWidth: 1)
                                )
                                .frame(width: 38, height: 38)
                            Image(systemName: step.action.symbol)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text(step.action.displayTitle)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                                if step.requiresConfirmation {
                                    Text("Confirm")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(GlassTheme.warmChampagne)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 2)
                                        .background(Capsule().fill(GlassTheme.warmChampagne.opacity(0.16)))
                                }
                            }

                            Text(stepDescription(step))
                                .font(.caption)
                                .foregroundStyle(GlassTheme.textSecondary)
                                .lineSpacing(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(GlassTheme.innerSurface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(GlassTheme.innerBorder, lineWidth: 1)
                            )
                    )
                }
            }

            // Privacy Guardrail Notes
            if !plan.privacyNotes.isEmpty {
                ForEach(plan.privacyNotes, id: \.self) { note in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "hand.raised.fill")
                            .font(.caption)
                            .foregroundStyle(GlassTheme.warning)
                            .padding(.top, 1)
                        Text(note)
                            .font(.caption)
                            .foregroundStyle(GlassTheme.warning)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(GlassTheme.warning.opacity(0.12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(GlassTheme.warning.opacity(0.30), lineWidth: 1)
                            )
                    )
                }
            }

            // Execution Status Banner
            if let statusText {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(GlassTheme.success)
                    Text(statusText)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(GlassTheme.success)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(GlassTheme.success.opacity(0.12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(GlassTheme.success.opacity(0.30), lineWidth: 1)
                        )
                )
            }

            // Action Buttons
            if onRun != nil || onSave != nil || plan.steps.contains(where: { $0.action.isAppleShortcutsSystemAction }) {
                VStack(spacing: 8) {
                    if plan.steps.contains(where: { $0.action.isAppleShortcutsSystemAction }) {
                        Button {
                            onSave?()
                            NativeExecutor.shared.openAppleShortcutsCreator(for: plan, store: store)
                        } label: {
                            Label("Save & Open Apple Shortcuts", systemImage: "square.grid.2x2.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(
                                    Capsule()
                                        .fill(GlassTheme.ctaGradient)
                                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                                )
                        }
                        .buttonStyle(.plain)
                    }

                    if onRun != nil || onSave != nil {
                        HStack(spacing: 10) {
                            if let onRun {
                                Button(action: onRun) {
                                    Label(plan.requiresConfirmation ? "Confirm & Run" : "Run Now", systemImage: "play.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.85)
                                        .frame(maxWidth: .infinity, minHeight: 44)
                                        .background(
                                            Capsule()
                                                .fill(
                                                    plan.steps.contains(where: { $0.action.isAppleShortcutsSystemAction })
                                                        ? AnyShapeStyle(Color.white.opacity(0.12))
                                                        : AnyShapeStyle(GlassTheme.ctaGradient)
                                                )
                                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                                        )
                                }
                                .buttonStyle(.plain)
                            }

                            if let onSave {
                                Button(action: onSave) {
                                    Label(isSaved ? "Saved" : "Save", systemImage: isSaved ? "checkmark" : "bookmark.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                        .padding(.horizontal, 18)
                                        .frame(maxWidth: onRun == nil ? .infinity : nil, minHeight: 44)
                                        .background(
                                            Capsule()
                                                .fill(isSaved ? AnyShapeStyle(GlassTheme.success.opacity(0.26)) : AnyShapeStyle(Color.white.opacity(0.12)))
                                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                                        )
                                }
                                .disabled(isSaved)
                                .fixedSize(horizontal: onRun != nil, vertical: false)
                                .buttonStyle(.plain)
                            }
                        }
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
            let body = (step.parameters["body"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return body.isEmpty ? "Pre-fill message to \(who)" : "To \(who): “\(body)”"
        case .createReminder:
            let title = step.parameters["title"] ?? "Reminder"
            if let mins = step.parameters["due_in_minutes"], !mins.isEmpty {
                return "\(title) • due in \(mins) min"
            }
            return title
        case .createNote:
            return step.parameters["body"] ?? "Quick note"
        case .openApp:
            let app = (step.parameters["app"] ?? "App").capitalized
            return "Launch \(app) on your iPhone"
        case .openCameraCapture:
            return "Opens iOS Camera with explicit capture controls"
        case .setVolume:
            let level = step.parameters["level"] ?? "0"
            return "Set iPhone media volume to \(level)% (via Apple Shortcuts)"
        case .setWiFi:
            let state = (step.parameters["state"] ?? "off").uppercased()
            return "Turn Wi-Fi \(state) (via Apple Shortcuts)"
        case .setBluetooth:
            let state = (step.parameters["state"] ?? "off").uppercased()
            return "Turn Bluetooth \(state) (via Apple Shortcuts)"
        case .setBrightness:
            let level = step.parameters["level"] ?? "30"
            return "Set screen brightness to \(level)% (via Apple Shortcuts)"
        case .setLowPowerMode:
            let state = (step.parameters["state"] ?? "on").uppercased()
            return "Turn Low Power Mode \(state) (via Apple Shortcuts)"
        case .setDoNotDisturb:
            let state = (step.parameters["state"] ?? "on").uppercased()
            return "Turn Do Not Disturb \(state) (via Apple Shortcuts)"
        case .customShortcut:
            return step.parameters["instruction"] ?? "Custom workflow"
        }
    }
}
