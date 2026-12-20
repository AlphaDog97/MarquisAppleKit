import SwiftUI

/// Controls the initial presentation of the interactive Metal renderer.
public enum BodyMapInitialPresentation: Sendable, Equatable {
    /// Preserve the original silhouette and per-side fade-in.
    case placeholder
    /// Reserve the layout, then show both completed frames together without fading.
    /// Use with no reveal request when the first frame must display all region colors.
    case completeFrame

    func isPresented(side: String, presentedSides: Set<String>, sideCount: Int) -> Bool {
        guard presentedSides.contains(side) else { return false }
        switch self {
        case .placeholder:
            return true
        case .completeFrame:
            return presentedSides.count == sideCount
        }
    }
}

private struct BodyMapInitialPresentationKey: EnvironmentKey {
    static let defaultValue: BodyMapInitialPresentation = .placeholder
}

extension EnvironmentValues {
    var bodyMapInitialPresentation: BodyMapInitialPresentation {
        get { self[BodyMapInitialPresentationKey.self] }
        set { self[BodyMapInitialPresentationKey.self] = newValue }
    }
}

public extension View {
    func bodyMapInitialPresentation(_ presentation: BodyMapInitialPresentation) -> some View {
        environment(\.bodyMapInitialPresentation, presentation)
    }
}
