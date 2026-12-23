import AppDesignTokens
import SwiftUI

/// A single flight. Create a new request each time the user confirms a selection.
public struct SelectionFlight<Item>: Identifiable {
    public let id = UUID()
    public let item: Item

    public init(_ item: Item) {
        self.item = item
    }
}

public enum SelectionFlightEndpoint: Hashable {
    case source
    case destination
}

public extension View {
    /// Marks the bounds of a source or destination graphic in the flight's container.
    /// In a collection, activate only the two graphics participating in the current request.
    func selectionFlightEndpoint(
        _ endpoint: SelectionFlightEndpoint,
        in namespace: Namespace.ID,
        isActive: Bool = true
    ) -> some View {
        anchorPreference(key: SelectionFlightAnchors.self, value: .bounds) {
            guard isActive else { return [:] }
            return [SelectionFlightAnchor(namespace: namespace, endpoint: endpoint): $0]
        }
    }

    /// Apply to a container that holds both endpoints. Keep the endpoints mounted until arrival.
    /// The graphic should size itself to the proposed bounds as the flight resizes it.
    /// Arrival clears the request. If motion is reduced or either endpoint is absent, arrival is immediate.
    func selectionFlight<Item, Graphic: View>(
        _ request: Binding<SelectionFlight<Item>?>,
        in namespace: Namespace.ID,
        animation: Animation = .easeInOut(duration: AppMotion.deliberateDuration),
        onArrival: @escaping (Item) -> Void = { _ in },
        @ViewBuilder graphic: @escaping (Item) -> Graphic
    ) -> some View {
        modifier(SelectionFlightModifier(
            request: request,
            namespace: namespace,
            animation: animation,
            onArrival: onArrival,
            graphic: graphic
        ))
    }
}

private struct SelectionFlightAnchor: Hashable {
    let namespace: Namespace.ID
    let endpoint: SelectionFlightEndpoint
}

private struct SelectionFlightAnchors: PreferenceKey {
    static var defaultValue: [SelectionFlightAnchor: Anchor<CGRect>] { [:] }

    static func reduce(
        value: inout [SelectionFlightAnchor: Anchor<CGRect>],
        nextValue: () -> [SelectionFlightAnchor: Anchor<CGRect>]
    ) {
        value.merge(nextValue(), uniquingKeysWith: { _, latest in latest })
    }
}

private struct SelectionFlightModifier<Item, Graphic: View>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var request: SelectionFlight<Item>?

    let namespace: Namespace.ID
    let animation: Animation
    let onArrival: (Item) -> Void
    let graphic: (Item) -> Graphic

    func body(content: Content) -> some View {
        content.overlayPreferenceValue(SelectionFlightAnchors.self) { anchors in
            if let flight = request {
                GeometryReader { proxy in
                    let source = anchors[SelectionFlightAnchor(namespace: namespace, endpoint: .source)]
                    let destination = anchors[SelectionFlightAnchor(namespace: namespace, endpoint: .destination)]

                    if !reduceMotion,
                       let source, let destination,
                       !proxy[source].isEmpty, !proxy[destination].isEmpty {
                        FlightAnimation(
                            source: proxy[source],
                            destination: proxy[destination],
                            graphic: graphic(flight.item),
                            animation: animation
                        ) {
                            finish(flight)
                        }
                    } else {
                        Color.clear.task {
                            if !Task.isCancelled {
                                finish(flight)
                            }
                        }
                    }
                }
                .id(flight.id)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
    }

    private func finish(_ flight: SelectionFlight<Item>) {
        guard request?.id == flight.id else { return }
        request = nil
        onArrival(flight.item)
    }
}

private struct FlightAnimation<Graphic: View>: View {
    @State private var progress: CGFloat = 0

    let source: CGRect
    let destination: CGRect
    let graphic: Graphic
    let animation: Animation
    let onArrival: () -> Void

    var body: some View {
        FlightGraphic(progress: progress, source: source, destination: destination, graphic: graphic)
            .task {
                await withCheckedContinuation { continuation in
                    withAnimation(animation) {
                        progress = 1
                    } completion: {
                        continuation.resume()
                    }
                }
                if !Task.isCancelled {
                    onArrival()
                }
            }
    }
}

private struct FlightGraphic<Graphic: View>: View, Animatable {
    nonisolated var progress: CGFloat
    let source: CGRect
    let destination: CGRect
    let graphic: Graphic

    nonisolated var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let arc = min(36, abs(destination.midY - source.midY) * 0.2) * 4 * progress * (1 - progress)
        graphic
            .frame(
                width: interpolate(source.width, destination.width),
                height: interpolate(source.height, destination.height)
            )
            .position(
                x: interpolate(source.midX, destination.midX) + arc,
                y: interpolate(source.midY, destination.midY)
            )
    }

    private func interpolate(_ start: CGFloat, _ end: CGFloat) -> CGFloat {
        start + (end - start) * progress
    }
}
