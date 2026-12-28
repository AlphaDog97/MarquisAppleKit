import SwiftUI

typealias AppIconProvider = @MainActor @Sendable (String, CGFloat) -> Image

private enum AppIconProviderKey: EnvironmentKey {
    static let defaultValue: AppIconProvider = { name, _ in Image(systemName: name) }
}

extension EnvironmentValues {
    var appIconProvider: AppIconProvider {
        get { self[AppIconProviderKey.self] }
        set { self[AppIconProviderKey.self] = newValue }
    }
}

public extension View {
    /// Supplies the images for component-owned icons in this view hierarchy.
    /// The arguments are the SF Symbol name and the suggested side length in points.
    /// By default, components use the system symbol with their existing font and tint.
    /// Return an original-rendering image at the suggested size for full-color artwork.
    func appIconProvider(
        _ provider: @escaping @MainActor @Sendable (_ systemName: String, _ size: CGFloat) -> Image
    ) -> some View {
        environment(\.appIconProvider, provider)
    }
}

struct AppIcon: View {
    @Environment(\.appIconProvider) private var image
    let systemName: String
    let size: CGFloat

    var body: some View {
        image(systemName, size)
    }
}
