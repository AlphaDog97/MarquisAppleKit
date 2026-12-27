import AppDesignComponents
import SwiftUI

struct ComponentExample: View {
    let component: CatalogComponent
    var isThumbnail = false
    var isVisible = true

    @State private var isComplete = false
    @State private var notificationsEnabled = true
    @State private var date: Date? = .now
    @State private var endDate: Date?
    @State private var isDateRange = false
    @State private var time = Date.now
    @State private var coachStep: Int?
    @State private var prompt: ActionPromptState?
    @State private var isSharePresented = false

    var body: some View {
        if isThumbnail || [.coachMarks, .actionPrompt, .altitude, .confirmation, .badgePicker,
                           .arcWheelPicker, .arcMenu, .notificationPanel].contains(component) {
            example
        } else {
            ScrollView {
                example
                    .frame(maxWidth: 460)
                    .padding(20)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    @ViewBuilder
    private var example: some View {
        switch component {
        case .swapStack, .confettiButton:
            InteractionDemo(
                example: component == .swapStack ? .swap : .confetti,
                isThumbnail: isThumbnail,
                isVisible: isVisible
            )
        case .confirmation:
            ConfirmationDemo(isThumbnail: isThumbnail)
        case .badgePicker:
            BadgePickerDemo(isThumbnail: isThumbnail)
        case .cardStack:
            CardStackDemo(isThumbnail: isThumbnail)
        case .arcWheelPicker:
            ArcWheelPickerDemo(isThumbnail: isThumbnail)
        case .arcMenu:
            ArcMenuDemo(isThumbnail: isThumbnail)
        case .arcIconPicker:
            ArcIconPickerDemo()
        case .primaryButton:
            PrimaryButton(
                isComplete ? "Completed" : "Continue",
                systemImage: isComplete ? "checkmark" : "arrow.forward",
                expandsHorizontally: isThumbnail
            ) {
                isComplete.toggle()
            }
        case .cardContainer:
            CardContainer {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Morning hike", systemImage: "mountain.2")
                        .font(.headline)
                    Text("4.8 km · 1 hr 20 min")
                        .foregroundStyle(.secondary)
                }
            }
        case .interactiveGlass:
            if #available(iOS 26.0, *) {
                Button {
                    isComplete.toggle()
                } label: {
                    InteractiveGlassCard(tint: .teal.opacity(0.2)) {
                        Label(isComplete ? "Saved" : "Save route", systemImage: isComplete ? "checkmark" : "bookmark")
                            .font(.headline)
                    }
                }
                .buttonStyle(.plain)
            } else {
                Label("Requires iOS 26", systemImage: "info.circle")
                    .foregroundStyle(.secondary)
            }
        case .settingsRow:
            CardContainer {
                SettingsRow(
                    systemImage: "bell",
                    title: "Reminders",
                    subtitle: isThumbnail ? nil : "Get notified about saved routes."
                ) {
                    Toggle("Reminders", isOn: $notificationsEnabled)
                        .labelsHidden()
                }
            }
        case .metricRow:
            CardContainer {
                MetricOverviewRow(title: "Distance", value: "4.8 km", subtitle: "Today")
            }
        case .datePicker:
            AppDatePicker(
                beginDate: $date,
                endDate: $endDate,
                isDateRange: $isDateRange,
                showsDateRangeToggle: !isThumbnail
            )
        case .clockPicker:
            CardContainer {
                AppClockTimePickerField(title: "Start time", selection: $time)
            }
        case .loading:
            LoadingStateView("Loading routes…", progress: isThumbnail ? nil : 0.65)
                .frame(minHeight: 160)
        case .empty:
            EmptyStateView(
                systemImage: "map",
                title: "No saved routes",
                message: "Saved routes appear here."
            )
        case .notificationPanel:
            NotificationPanelDemo(isThumbnail: isThumbnail)
        case .coachMarks:
            coachExample
        case .actionPrompt:
            promptExample
        case .sharePreview:
            shareExample
        case .bodyMap:
            BodyMap(regions: [
                .init(id: .chest, color: .orange),
                .init(id: .quadriceps, color: .teal)
            ])
            .bodyMapRenderingMode(isThumbnail ? .staticExport : .automatic)
            .frame(height: isThumbnail ? 260 : 360)
        case .altitude:
            AltitudeDemo(isThumbnail: isThumbnail, isVisible: isVisible)
        case .selectableBarChart:
            MetricEffectsDemo(effect: .barChart, isThumbnail: isThumbnail, isVisible: isVisible)
        case .segmentedProgress:
            MetricEffectsDemo(effect: .segmentedProgress, isThumbnail: isThumbnail, isVisible: isVisible)
        case .intensityGauge:
            MetricEffectsDemo(effect: .zoneGauge, isThumbnail: isThumbnail, isVisible: isVisible)
        case .bearing:
            SignalEffectsDemo(effect: .bearing, isThumbnail: isThumbnail, isVisible: isVisible)
        case .liveCaptions:
            SignalEffectsDemo(effect: .captions, isThumbnail: isThumbnail, isVisible: isVisible)
        case .voiceActivity:
            SignalEffectsDemo(effect: .voiceActivity, isThumbnail: isThumbnail, isVisible: isVisible)
        case .arcProgress:
            ScheduleEffectsDemo(effect: .arcProgress, isThumbnail: isThumbnail, isVisible: isVisible)
        case .scheduleTimeline:
            ScheduleEffectsDemo(effect: .timeline, isThumbnail: isThumbnail, isVisible: isVisible)
        case .milestoneProgress:
            MilestoneProgressDemo(isThumbnail: isThumbnail, isVisible: isVisible)
        case .swipeInbox:
            ActivityEffectsDemo(effect: .inbox, isThumbnail: isThumbnail, isVisible: isVisible)
        case .elapsedTime:
            ActivityEffectsDemo(effect: .timer, isThumbnail: isThumbnail, isVisible: isVisible)
        case .streakHeatmap:
            ActivityEffectsDemo(effect: .streak, isThumbnail: isThumbnail, isVisible: isVisible)
        case .progressChecklist:
            ActivityEffectsDemo(effect: .checklist, isThumbnail: isThumbnail, isVisible: isVisible)
        }
    }

    private var coachExample: some View {
        let target: CoachMarkTargetID = "route"
        let flow = CoachMarkFlow(id: "route-tips", steps: [
            CoachMarkStep(
                id: "save-route",
                targetID: target,
                title: "Keep a route",
                message: "Save it to find it again.",
                iconSystemName: "bookmark"
            )
        ])

        return VStack {
            Button("Save route", systemImage: "bookmark") {
                coachStep = 0
            }
            .buttonStyle(.borderedProminent)
            .coachMarkTarget(target)

            if isThumbnail {
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, isThumbnail ? 30 : 0)
        .coachMarkFlow(flow, currentStepIndex: isThumbnail ? .constant(0) : $coachStep)
    }

    @ViewBuilder
    private var promptExample: some View {
        if isThumbnail {
            CardContainer {
                VStack(spacing: 8) {
                    Image(systemName: ActionPromptStyle.completion.defaultIconSystemName)
                        .font(.title)
                        .foregroundStyle(.green)
                    Text("Route saved")
                        .font(.headline)
                    Text("Find it in your saved routes.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Text("Done")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.green)
                }
                .frame(maxWidth: .infinity)
            }
        } else {
            Button("Show prompt") {
                prompt = ActionPromptState(
                    style: .completion,
                    title: "Route saved",
                    message: "Find it in your saved routes.",
                    actions: [.init("Done", role: .primary)]
                )
            }
            .buttonStyle(.borderedProminent)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .actionPrompt($prompt)
        }
    }

    private var shareExample: some View {
        VStack(spacing: 16) {
            AppSharePreviewCard(brand: .init(name: "Trail Notes"), accent: .teal) {
                shareContent
            }
            .clipShape(.rect(cornerRadius: 16))

            if !isThumbnail {
                Button("Open share preview", systemImage: "square.and.arrow.up") {
                    isSharePresented = true
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .sheet(isPresented: $isSharePresented) {
            AppSharePreviewSheet(brand: .init(name: "Trail Notes"), accent: .teal, contentWidth: 380) {
                shareContent
            }
        }
    }

    private var shareContent: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Morning hike")
                .font(.title2.bold())
            Text("4.8 km · 312 m elevation gain")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}
