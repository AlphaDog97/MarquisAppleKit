import AppDesignComponents
import SwiftUI

struct NotificationPanelDemo: View {
    let isThumbnail: Bool

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var bellFocused: Bool
    @State private var items = NotificationPanelDemo.sampleItems
    @State private var isPresented = false
    @State private var appearance = PanelAppearance()

    private struct PanelAppearance: Equatable {
        var blurRadius = 6.0
        var backdropOpacity = 0.24
        var shadowOpacity = 0.0

        var shadow: ShadowStyle? {
            guard shadowOpacity > 0 else { return nil }
            return .drop(color: .black.opacity(shadowOpacity), radius: 10, y: 4)
        }
    }

    var body: some View {
        if isThumbnail {
            panel(maximumContentHeight: nil, onDismiss: nil)
        } else {
            GeometryReader { geometry in
                let wide = geometry.size.width > geometry.size.height
                let layout = wide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))

                layout {
                    preview
                    // Keep the controls outside the modal backdrop for live comparisons.
                    ViewThatFits(in: .vertical) {
                        appearanceControls
                        ScrollView { appearanceControls }
                    }
                    .frame(
                        maxWidth: wide ? min(380, geometry.size.width * 0.45) : .infinity,
                        maxHeight: wide ? .infinity : geometry.size.height * 0.45
                    )
                }
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .onChange(of: isPresented) { _, presented in
                bellFocused = !presented
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var preview: some View {
        GeometryReader { geometry in
            inboxScreen
                .islandPresentation(
                    isPresented: $isPresented,
                    backgroundBlurRadius: appearance.blurRadius,
                    backdropOpacity: appearance.backdropOpacity,
                    panelShadow: appearance.shadow
                ) {
                    panel(
                        maximumContentHeight: min(340, max(88, geometry.size.height - 144)),
                        onDismiss: { isPresented = false }
                    )
                }
        }
    }

    private var appearanceControls: some View {
        CardContainer {
            VStack(spacing: 8) {
                HStack {
                    Text("Panel appearance")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button("Reset", systemImage: "arrow.counterclockwise") {
                        appearance = PanelAppearance()
                    }
                    .frame(minHeight: 44)
                    .disabled(appearance == PanelAppearance())
                    .accessibilityLabel("Reset appearance to defaults")
                }

                slider("Background blur", value: $appearance.blurRadius, in: 0...20, step: 1,
                       display: Text("\(Int(appearance.blurRadius)) pt"))
                    .disabled(reduceMotion)
                if reduceMotion {
                    Text("Reduce Motion turns off background blur.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                slider("Backdrop opacity", value: $appearance.backdropOpacity, in: 0...1, step: 0.01,
                       display: Text(appearance.backdropOpacity, format: .percent))
                slider("Panel shadow", value: $appearance.shadowOpacity, in: 0...1, step: 0.01,
                       display: appearance.shadowOpacity == 0 ? Text("Off") : Text(appearance.shadowOpacity, format: .percent))
            }
        }
        .frame(maxWidth: 460)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
    }

    private func slider(
        _ title: LocalizedStringKey,
        value: Binding<Double>,
        in range: ClosedRange<Double>,
        step: Double,
        display: Text
    ) -> some View {
        VStack(spacing: 2) {
            LabeledContent(title) { display.monospacedDigit() }
                .font(.subheadline)
                .accessibilityHidden(true)
            Slider(value: value, in: range, step: step) { Text(title) }
                .labelsHidden()
                .accessibilityValue(display)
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

                    Button(action: { isPresented = true }) {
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
        .safeAreaInset(edge: .bottom) {
            Button("Preview panel", systemImage: "bell") { isPresented = true }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.bottom, 12)
        }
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
