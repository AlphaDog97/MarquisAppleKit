import SwiftUI

struct ComponentCatalog: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var path: [CatalogComponent] = []

    private let spacing: CGFloat = 12

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 24) {
                    ForEach(ComponentGroup.allCases) { group in
                        Section {
                            LazyVGrid(columns: columns, alignment: .leading, spacing: spacing) {
                                ForEach(group.components) { component in
                                    NavigationLink(value: component) {
                                        CatalogCard(component: component, isVisible: path.isEmpty)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(component.rawValue)
                                }
                            }
                        } header: {
                            Text(group.rawValue)
                                .font(.title3.weight(.semibold))
                                .accessibilityAddTraits(.isHeader)
                        }
                    }
                }
                .frame(maxWidth: 1_080)
                .padding(16)
                .frame(maxWidth: .infinity)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Components")
            .navigationDestination(for: CatalogComponent.self) { component in
                ComponentExample(component: component)
                    .navigationTitle(component.rawValue)
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
    }

    private var columns: [GridItem] {
        let size: GridItem.Size = dynamicTypeSize.isAccessibilitySize
            ? .flexible()
            : .adaptive(minimum: 148, maximum: 260)
        return [GridItem(size, spacing: spacing)]
    }
}

private struct CatalogCard: View {
    let component: CatalogComponent
    let isVisible: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            GeometryReader { proxy in
                let size = component.previewSize
                let scale = min(proxy.size.width / size.width, proxy.size.height / size.height)

                ComponentExample(component: component, isThumbnail: true, isVisible: isVisible)
                    .dynamicTypeSize(.large)
                    .frame(width: size.width, height: size.height)
                    .scaleEffect(min(scale, 1))
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
            }
            .padding(8)
            .aspectRatio(1.12, contentMode: .fit)
            .background(Color(uiColor: .tertiarySystemFill))
            .clipShape(.rect(cornerRadius: 14))
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            HStack(spacing: 6) {
                Text(component.rawValue)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2, reservesSpace: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(10)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
        .contentShape(.rect(cornerRadius: 20))
    }
}

enum CatalogComponent: String, Identifiable {
    case primaryButton = "Primary Button"
    case cardContainer = "Card Container"
    case interactiveGlass = "Interactive Glass Card"
    case settingsRow = "Settings Row"
    case metricRow = "Metric Overview Row"
    case datePicker = "Date Picker"
    case clockPicker = "Clock Time Pickers"
    case loading = "Loading State"
    case empty = "Empty State"
    case notificationPanel = "Notification Panel"
    case coachMarks = "Coach Marks"
    case actionPrompt = "Action Prompt"
    case sharePreview = "Share Preview"
    case bodyMap = "Body Map"
    case swapStack = "Swap Stack"
    case confettiButton = "Confetti Button"
    case confirmation = "Slide to Confirm"
    case badgePicker = "Preview Picker"
    case cardStack = "Stack, Wheel, Ring & Slant"
    case arcWheelPicker = "Arc Wheel Picker"
    case arcMenu = "Arc Menu"
    case arcIconPicker = "Arc Icon Picker"
    case altitude = "Altitude"
    case selectableBarChart = "Selectable Bar Chart"
    case segmentedProgress = "Segmented Progress"
    case intensityGauge = "Intensity Zone Gauge"
    case bearing = "Bearing & Distance"
    case liveCaptions = "Live Captions"
    case voiceActivity = "Voice Activity"
    case arcProgress = "Arc Progress"
    case scheduleTimeline = "Schedule Timeline"
    case milestoneProgress = "Milestone Progress"
    case swipeInbox = "Swipe Inbox"
    case elapsedTime = "Timer & Progress"
    case streakHeatmap = "Streak Heatmap"
    case progressChecklist = "Progress Checklist"

    var id: Self { self }

    var previewSize: CGSize {
        switch self {
        case .datePicker: CGSize(width: 320, height: 380)
        case .coachMarks: CGSize(width: 290, height: 290)
        case .bodyMap: CGSize(width: 225, height: 260)
        case .swapStack, .confettiButton: CGSize(width: 280, height: 248)
        case .altitude: CGSize(width: 250, height: 256)
        case .badgePicker: CGSize(width: 320, height: 410)
        case .cardStack: CGSize(width: 320, height: 425)
        case .arcWheelPicker: CGSize(width: 320, height: 310)
        case .arcMenu: CGSize(width: 320, height: 240)
        case .arcIconPicker: CGSize(width: 320, height: 184)
        case .notificationPanel: CGSize(width: 320, height: 350)
        case .milestoneProgress: CGSize(width: 340, height: 128)
        case .selectableBarChart, .segmentedProgress, .intensityGauge,
             .bearing, .liveCaptions, .voiceActivity, .arcProgress, .scheduleTimeline,
             .swipeInbox, .elapsedTime, .streakHeatmap, .progressChecklist:
            CGSize(width: 270, height: 306)
        default: CGSize(width: 250, height: 192)
        }
    }
}

private enum ComponentGroup: String, CaseIterable, Identifiable {
    case controls = "Controls & Layout"
    case interactions = "Interactions"
    case pickers = "Date & Time"
    case states = "Content States"
    case presentations = "Presentations"
    case visualization = "Visualization"
    case motion = "Motion & Data"

    var id: Self { self }

    var components: [CatalogComponent] {
        switch self {
        case .controls: [.primaryButton, .cardContainer, .interactiveGlass, .settingsRow, .metricRow]
        case .interactions:
            [.swapStack, .confettiButton, .confirmation, .badgePicker, .cardStack, .arcIconPicker, .arcWheelPicker, .arcMenu]
        case .pickers: [.datePicker, .clockPicker]
        case .states: [.loading, .empty]
        case .presentations: [.coachMarks, .actionPrompt, .notificationPanel, .sharePreview]
        case .visualization: [.bodyMap, .altitude]
        case .motion:
            [
                .selectableBarChart, .segmentedProgress, .intensityGauge,
                .bearing, .liveCaptions, .voiceActivity, .arcProgress, .scheduleTimeline, .milestoneProgress,
                .swipeInbox, .elapsedTime, .streakHeatmap, .progressChecklist
            ]
        }
    }
}
