import Accessibility
import AppDesignTokens
import SwiftUI

/// A transient status with caller-localized text, including any formatted trailing value.
public struct StatusBanner: Equatable {
    fileprivate let title: String
    fileprivate let message: String?
    fileprivate let systemImage: String?
    fileprivate let trailing: String?
    fileprivate let tint: Color?
    fileprivate let accessibilityIdentifier: String?

    public init(
        title: String,
        message: String? = nil,
        systemImage: String? = nil,
        trailing: String? = nil,
        tint: Color? = nil,
        accessibilityIdentifier: String? = nil
    ) {
        self.title = title
        self.message = message
        self.systemImage = systemImage
        self.trailing = trailing
        self.tint = tint
        self.accessibilityIdentifier = accessibilityIdentifier
    }

    fileprivate var announcement: String {
        [title, message, trailing].compactMap { $0 }.joined(separator: ", ")
    }
}

/// A separate action keeps banner text equatable and leaves informational banners touch-through.
public struct StatusBannerAction {
    let title: String
    let perform: @MainActor () -> Void

    public init(_ title: String, perform: @escaping @MainActor () -> Void) {
        self.title = title
        self.perform = perform
    }
}

public extension View {
    /// Apply to a screen's outer container. Update the value in place or pass nil to dismiss.
    func statusBanner(
        _ banner: StatusBanner?,
        edge: VerticalEdge = .top,
        announcesChanges: Bool = true,
        action: StatusBannerAction? = nil
    ) -> some View {
        overlay(alignment: edge == .top ? .top : .bottom) {
            StatusBannerOverlay(banner: banner, edge: edge, announcesChanges: announcesChanges, action: action)
                .allowsHitTesting(banner != nil && action != nil)
        }
    }
}

private struct StatusBannerOverlay: View {
    @Environment(\.appTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let banner: StatusBanner?
    let edge: VerticalEdge
    let announcesChanges: Bool
    let action: StatusBannerAction?

    var body: some View {
        ZStack {
            if let banner {
                identifiedCard(banner)
                    .transition(reduceMotion ? .opacity : .move(edge: edge == .top ? .top : .bottom).combined(with: .opacity))
            }
        }
        .padding(.horizontal, AppSpacing.medium)
        .padding(edge == .top ? .top : .bottom, AppSpacing.small)
        .animation(reduceMotion ? nil : AppMotion.standard, value: banner)
        .onChange(of: banner?.announcement, initial: true) { _, announcement in
            if announcesChanges, let announcement {
                AccessibilityNotification.Announcement(announcement).post()
            }
        }
    }

    @ViewBuilder
    private func identifiedCard(_ banner: StatusBanner) -> some View {
        if let identifier = banner.accessibilityIdentifier {
            card(banner).accessibilityIdentifier(identifier)
        } else {
            card(banner)
        }
    }

    private func card(_ banner: StatusBanner) -> some View {
        let tint = banner.tint ?? theme.primary
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.extraSmall))
            : AnyLayout(HStackLayout(spacing: AppSpacing.small))

        return HStack(spacing: AppSpacing.small) {
            if let systemImage = banner.systemImage {
                AppIcon(systemName: systemImage, size: 26)
                    .font(.title2)
                    .foregroundStyle(tint)
                    .accessibilityHidden(true)
            }
            layout {
                VStack(alignment: .leading, spacing: AppSpacing.extraSmall) {
                    Text(banner.title)
                        .appTextStyle(.control)
                        .foregroundStyle(theme.textPrimary)
                    if let message = banner.message {
                        Text(message)
                            .appTextStyle(.metadata)
                            .foregroundStyle(theme.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if let trailing = banner.trailing {
                    Text(trailing)
                        .appTextStyle(.metricCompact)
                        .foregroundStyle(tint)
                }
                if let action {
                    Button {
                        action.perform()
                    } label: {
                        Text(verbatim: action.title)
                            .appTextStyle(.control)
                            .foregroundStyle(theme.textPrimary)
                            .padding(.horizontal, AppSpacing.small)
                            .frame(minWidth: 44, minHeight: 44)
                            .background(tint.opacity(0.14), in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .layoutPriority(1)
                }
            }
        }
        .multilineTextAlignment(.leading)
        .contentTransition(.opacity)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 12)
        .padding(.horizontal, AppSpacing.medium)
        .frame(maxWidth: 460)
        .background(theme.surface, in: .rect(cornerRadius: AppRadius.large))
        .shadow(color: .black.opacity(0.14), radius: 12, y: 4)
        .accessibilityElement(children: action == nil ? .combine : .contain)
    }
}
