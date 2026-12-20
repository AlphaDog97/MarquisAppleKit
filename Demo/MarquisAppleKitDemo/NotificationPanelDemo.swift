import AppDesignComponents
import SwiftUI

struct NotificationPanelDemo: View {
    let isThumbnail: Bool

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var bellFocused: Bool
    @State private var items = NotificationPanelDemo.sampleItems
    @State private var isPresented = false

    var body: some View {
        if isThumbnail {
            panel(maximumContentHeight: nil, onDismiss: nil)
        } else {
            GeometryReader { geometry in
                let topPadding: CGFloat = 8
                let islandDistance = topPadding + geometry.safeAreaInsets.top / 2 + 16

                ZStack(alignment: .top) {
                    inboxScreen
                        .blur(radius: isPresented && !reduceMotion ? 6 : 0)
                        .allowsHitTesting(!isPresented)
                        .accessibilityHidden(isPresented)

                    if isPresented {
                        Color.black.opacity(0.24)
                            .ignoresSafeArea()
                            .onTapGesture(perform: closePanel)
                            .accessibilityHidden(true)
                            .transition(.opacity)
                            .zIndex(1)
                    }

                    // Keep the panel measured while closed so opening uses its actual content height.
                    panel(
                        maximumContentHeight: min(340, max(88, geometry.size.height - 144)),
                        onDismiss: closePanel
                    )
                    .frame(maxWidth: 460)
                    .modifier(IslandPanelReveal(
                        progress: reduceMotion || isPresented ? 1 : 0,
                        islandDistance: islandDistance
                    ))
                    .opacity(reduceMotion && !isPresented ? 0 : 1)
                    .allowsHitTesting(isPresented)
                    .accessibilityHidden(!isPresented)
                    .accessibilityAddTraits(.isModal)
                    .accessibilityAction(.escape, closePanel)
                    .padding(.horizontal, 10)
                    .padding(.top, topPadding)
                    .zIndex(2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var inboxScreen: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: 8) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.backward")
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Back")

                    Text("Trip updates")
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Button(action: { setPresented(true) }) {
                        Image(systemName: "bell")
                            .font(.headline)
                            .frame(width: 44, height: 44)
                            .background(.background, in: Circle())
                            .overlay(alignment: .topTrailing) {
                                if !items.isEmpty {
                                    Circle()
                                        .fill(.orange)
                                        .frame(width: 8, height: 8)
                                        .padding(5)
                                }
                            }
                    }
                    .accessibilityLabel("Notifications")
                    .accessibilityFocused($bellFocused)
                }
                .buttonStyle(.plain)

                CardContainer {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("North Loop")
                            .font(.headline)
                        Label("Offline map ready", systemImage: "map")
                            .foregroundStyle(.secondary)
                    }
                }

                if items.isEmpty {
                    Button("Restore notifications", systemImage: "arrow.counterclockwise") {
                        items = Self.sampleItems
                    }
                }
            }
            .frame(maxWidth: 460)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
    }

    private func setPresented(_ presented: Bool) {
        if presented {
            bellFocused = false
        }
        withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.46, bounce: 0)) {
            isPresented = presented
        }
    }

    private func closePanel() {
        setPresented(false)
        bellFocused = true
    }

    private func panel(maximumContentHeight: CGFloat?, onDismiss: (() -> Void)?) -> some View {
        NotificationPanel(
            items: items,
            emptyState: EmptyStateView(
                systemImage: "bell.badge",
                title: String(localized: "All caught up"),
                message: String(localized: "New trip updates will appear here."),
                fillsAvailableSpace: false
            ),
            maximumContentHeight: maximumContentHeight,
            onClear: { items.removeAll() },
            onDismiss: onDismiss
        ) { item in
            HStack(spacing: 12) {
                Image(systemName: item.symbol)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.tint)
                    .frame(width: 40, height: 40)
                    .background(.tint.opacity(0.12), in: .rect(cornerRadius: 10))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title)
                        .font(.subheadline.weight(.semibold))
                    Text(item.message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(10)
            .background(.background, in: .rect(cornerRadius: 12))
            .accessibilityElement(children: .combine)
        }
    }

    private struct Notice: Identifiable {
        let id: String
        let title: LocalizedStringKey
        let message: LocalizedStringKey
        let symbol: String
    }

    private static let sampleItems = [
        Notice(id: "map", title: "Map downloaded", message: "North Loop is ready offline.", symbol: "map"),
        Notice(id: "weather", title: "Weather update", message: "Rain expected this afternoon.", symbol: "cloud.rain"),
        Notice(id: "route", title: "Route shared", message: "Sam sent a weekend route.", symbol: "point.topleft.down.to.point.bottomright.curvepath"),
        Notice(id: "packing", title: "Packing reminder", message: "Check your gear list.", symbol: "backpack")
    ]
}

private struct IslandPanelReveal: ViewModifier, Animatable {
    nonisolated var progress: CGFloat
    let islandDistance: CGFloat

    nonisolated var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content
            .opacity(max(0, (progress - 0.25) / 0.75))
            .background(.black.opacity(1 - progress))
            .clipShape(IslandPanelMask(progress: progress))
            .contentShape(IslandPanelMask(progress: progress))
            .offset(y: -islandDistance * (1 - progress))
            .opacity(min(1, progress * 8))
    }
}

private struct IslandPanelMask: Shape {
    let progress: CGFloat

    func path(in rect: CGRect) -> Path {
        let islandWidth = min(122, rect.width)
        let islandHeight = min(34, rect.height)
        let width = islandWidth + (rect.width - islandWidth) * progress
        let height = islandHeight + (rect.height - islandHeight) * progress
        let frame = CGRect(x: rect.midX - width / 2, y: rect.minY, width: width, height: height)
        return Path(roundedRect: frame, cornerRadius: 17)
    }
}
