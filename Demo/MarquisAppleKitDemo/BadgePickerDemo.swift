import AppDesignComponents
import SwiftUI

struct BadgePickerDemo: View {
    let isThumbnail: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var flightNamespace
    @State private var selected: Badge.ID? = .forest
    @State private var applied: Badge = .mountain
    @State private var flight: SelectionFlight<Badge>?

    var body: some View {
        VStack(spacing: 12) {
            profile

            if isThumbnail {
                picker
            } else {
                ScrollView {
                    picker
                        .padding(.bottom, 16)
                }
            }
        }
        .frame(maxWidth: 460)
        .padding(isThumbnail ? 0 : 16)
        .frame(maxWidth: .infinity)
        .selectionFlight($flight, in: flightNamespace, onArrival: { applied = $0 }) { badge in
            BadgeArtwork(badge: badge)
        }
    }

    private var profile: some View {
        CardContainer {
            HStack(spacing: 12) {
                BadgeArtwork(badge: applied)
                    .frame(width: 54, height: 54)
                    .selectionFlightEndpoint(.destination, in: flightNamespace)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Profile badge")
                        .font(.headline)
                    Text(applied.title)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)

                Spacer(minLength: 0)
            }
        }
    }

    private var picker: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                Text("Choose a badge")
                    .font(.headline)

                PreviewPicker(
                    items: Badge.allCases,
                    selection: $selected,
                    confirmTitle: Text("Use this badge"),
                    accessibilityLabel: { Text($0.title) }
                ) { badge in
                    VStack(spacing: 8) {
                        BadgeArtwork(badge: badge)
                            .frame(width: isThumbnail ? 80 : 108, height: isThumbnail ? 80 : 108)
                            .selectionFlightEndpoint(.source, in: flightNamespace)
                            .opacity(flight == nil || reduceMotion ? 1 : 0)

                        Text(badge.title)
                            .font(.subheadline.weight(.semibold))
                    }
                } thumbnail: { badge in
                    BadgeArtwork(badge: badge)
                        .frame(width: 40, height: 40)
                } onConfirm: { badge in
                    guard flight == nil else { return }
                    flight = SelectionFlight(badge)
                }
                .disabled(flight != nil)
            }
        }
    }
}

private enum Badge: CaseIterable, Identifiable {
    case mountain
    case forest
    case coast
    case sunrise

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .mountain: "Mountain"
        case .forest: "Forest"
        case .coast: "Coast"
        case .sunrise: "Sunrise"
        }
    }

    var symbol: String {
        switch self {
        case .mountain: "mountain.2.fill"
        case .forest: "tree.fill"
        case .coast: "water.waves"
        case .sunrise: "sunrise.fill"
        }
    }

    var color: Color {
        switch self {
        case .mountain: .indigo
        case .forest: .green
        case .coast: .cyan
        case .sunrise: .orange
        }
    }
}

private struct BadgeArtwork: View {
    let badge: Badge

    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height)

            ZStack {
                Circle().fill(badge.color.opacity(0.18))
                Circle().strokeBorder(badge.color.opacity(0.35), lineWidth: size * 0.04)
                Image(systemName: badge.symbol)
                    .font(.system(size: size * 0.49, weight: .semibold))
                    .foregroundStyle(badge.color)
            }
        }
        .accessibilityHidden(true)
    }
}
