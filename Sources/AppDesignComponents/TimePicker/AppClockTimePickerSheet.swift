import AppDesignTokens
import SwiftUI

struct AppClockTimePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.calendar) private var calendar

    let title: String
    @Binding var selection: Date
    let validRange: ClosedRange<Date>?
    let tint: Color?
    let showsDatePicker: Bool
    let labels: AppClockTimePickerLabels
    let inputStyle: AppClockTimePickerInputStyle

    @State private var phase: AppClockTimePickerPhase = .hour

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.large) {
                    if usesSystemPicker {
                        systemPicker
                            .padding(.horizontal, AppSpacing.large)
                    } else {
                        timeHeader

                        if showsDatePicker {
                            dateSelectionRow
                        }

                        AppClockTimePickerDial(
                            selection: $selection,
                            validRange: validRange,
                            phase: $phase,
                            tint: tint
                        )
                        .padding(.horizontal, AppSpacing.medium)
                    }
                }
                .padding(.vertical, AppSpacing.medium)
            }
            .scrollBounceBehavior(.basedOnSize)
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        AppIcon(systemName: "checkmark", size: 24)
                    }
                    .font(.body.weight(.semibold))
                    .foregroundStyle(accent)
                    .accessibilityLabel(labels.doneAccessibilityLabel)
                }
            }
        }
        .appClockPickerPresentation(showsDatePicker: showsDatePicker)
    }

    private var usesSystemPicker: Bool {
        switch inputStyle {
        case .automatic: dynamicTypeSize.isAccessibilitySize || voiceOverEnabled
        case .dial: false
        case .system: true
        }
    }

    private var systemPicker: some View {
        let components: DatePickerComponents = showsDatePicker ? [.date, .hourAndMinute] : .hourAndMinute

        return Group {
            if let validRange {
                DatePicker(title, selection: $selection, in: validRange, displayedComponents: components)
            } else {
                DatePicker(title, selection: $selection, displayedComponents: components)
            }
        }
        .datePickerStyle(.compact)
        .tint(accent)
    }

    private var accent: Color {
        tint ?? theme.primary
    }

    private var timeHeader: some View {
        HStack(spacing: AppSpacing.small) {
            headerButton(
                text: appTwoDigit(hour),
                phase: .hour,
                accessibilityLabel: labels.hourAccessibilityLabel
            )

            Text(":")
                .font(.system(size: 54, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.72))
                .padding(.bottom, 6)

            headerButton(
                text: appTwoDigit(minute),
                phase: .minute,
                accessibilityLabel: labels.minuteAccessibilityLabel
            )
        }
        .monospacedDigit()
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.large)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous)
                .fill(accent)
        )
        .padding(.horizontal, AppSpacing.large)
    }

    private var dateSelectionRow: some View {
        HStack(spacing: AppSpacing.small) {
            Text(title)
                .appTextStyle(.metadata)
                .foregroundStyle(theme.textSecondary)

            Spacer()

            if let validRange {
                DatePicker(
                    title,
                    selection: $selection,
                    in: validRange,
                    displayedComponents: .date
                )
                .labelsHidden()
                .datePickerStyle(.compact)
                .tint(accent)
            } else {
                DatePicker(
                    title,
                    selection: $selection,
                    displayedComponents: .date
                )
                .labelsHidden()
                .datePickerStyle(.compact)
                .tint(accent)
            }
        }
        .padding(.horizontal, AppSpacing.large)
    }

    private func headerButton(
        text: String,
        phase targetPhase: AppClockTimePickerPhase,
        accessibilityLabel: String
    ) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : AppMotion.quick) {
                phase = targetPhase
            }
        } label: {
            Text(text)
                .font(.system(size: 64, weight: .medium, design: .rounded))
                .foregroundStyle(phase == targetPhase ? .white : .white.opacity(0.52))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(text)
        .accessibilityAddTraits(phase == targetPhase ? .isSelected : [])
    }

    private var hour: Int {
        calendar.component(.hour, from: selection)
    }

    private var minute: Int {
        calendar.component(.minute, from: selection)
    }
}

private extension View {
    @ViewBuilder
    func appClockPickerPresentation(showsDatePicker: Bool) -> some View {
        #if os(iOS)
        presentationDetents([.height(showsDatePicker ? 560 : 500), .large])
            .presentationDragIndicator(.visible)
        #else
        self
        #endif
    }
}
