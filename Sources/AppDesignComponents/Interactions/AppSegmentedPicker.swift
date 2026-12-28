import AppCore
import AppDesignTokens
import SwiftUI
#if os(macOS)
import AppKit
#endif

/// A single selection among a small set of stable, localized options.
/// The binding is the only selection state. Updating it externally never triggers feedback.
public struct AppSegmentedPicker<Value: Hashable>: View {
    public struct Option: Identifiable {
        public let id: Value
        let title: LocalizedStringKey
        let systemImage: String?
        let accessibilityIdentifier: String?

        public init(
            _ value: Value,
            _ title: LocalizedStringKey,
            systemImage: String? = nil,
            accessibilityIdentifier: String? = nil
        ) {
            id = value
            self.title = title
            self.systemImage = systemImage
            self.accessibilityIdentifier = accessibilityIdentifier
        }
    }

    @Environment(\.appTheme) private var theme
    @ScaledMetric(relativeTo: .subheadline) private var iconSize: CGFloat = 18
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiate
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.layoutDirection) private var direction
    @FocusState private var focusedValue: Value?
    @Namespace private var highlight
    @Binding private var selection: Value

    private let label: LocalizedStringKey
    private let options: [Option]
    private let tint: Color?
    private let unselectedColor: Color?
    private let selectionBackground: Color?
    private let minimumHeight: CGFloat
    private let cornerRadius: CGFloat
    private let feedbackEnabled: Bool

    /// Values must be unique. A missing selection leaves all options unselected.
    public init(
        _ label: LocalizedStringKey,
        selection: Binding<Value>,
        options: [Option],
        tint: Color? = nil,
        unselectedColor: Color? = nil,
        selectionBackground: Color? = nil,
        minimumHeight: CGFloat = 44,
        cornerRadius: CGFloat = 6,
        feedbackEnabled: Bool = true
    ) {
        precondition(Set(options.map(\.id)).count == options.count, "Segment values must be unique")
        precondition(minimumHeight.isFinite && minimumHeight > 0)
        precondition(cornerRadius.isFinite && cornerRadius >= 0)
        self.label = label
        _selection = selection
        self.options = options
        self.tint = tint
        self.unselectedColor = unselectedColor
        self.selectionBackground = selectionBackground
        self.minimumHeight = minimumHeight
        self.cornerRadius = cornerRadius
        self.feedbackEnabled = feedbackEnabled
    }

    public var body: some View {
        if !options.isEmpty {
            AppSegmentedPickerLayout(accessibilitySize: typeSize.isAccessibilitySize) {
                ForEach(options) { option in
                    if let identifier = option.accessibilityIdentifier {
                        button(option).accessibilityIdentifier(identifier)
                    } else {
                        button(option)
                    }
                }
            }
            .animation(reduceMotion ? nil : AppMotion.spring, value: selection)
            .opacity(isEnabled ? 1 : 0.55)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(label))
        }
    }

    private func button(_ option: Option) -> some View {
        let selected = selection == option.id
        let accent = tint ?? theme.primary
        return Button {
            select(option.id, enabled: isEnabled)
        } label: {
            HStack(spacing: AppSpacing.small) {
                if let icon = option.systemImage {
                    AppIcon(systemName: icon, size: iconSize).accessibilityHidden(true)
                }
                Text(option.title)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .appTextStyle(.control)
            .foregroundStyle(selected ? accent : (unselectedColor ?? theme.textSecondary))
            .padding(.horizontal, AppSpacing.small)
            .padding(.vertical, AppSpacing.extraSmall)
            .frame(minWidth: 44, maxWidth: .infinity, minHeight: minimumHeight, maxHeight: .infinity)
            .background {
                if selected { indicator(accent) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        #if os(macOS) || os(iOS)
        .focused($focusedValue, equals: option.id)
        .onKeyPress(.leftArrow) { move(from: option.id, by: direction == .leftToRight ? -1 : 1) }
        .onKeyPress(.rightArrow) { move(from: option.id, by: direction == .leftToRight ? 1 : -1) }
        .onKeyPress(.upArrow) { move(from: option.id, by: -1) }
        .onKeyPress(.downArrow) { move(from: option.id, by: 1) }
        #endif
        .accessibilityLabel(Text(option.title))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func indicator(_ accent: Color) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return shape.fill(selectionBackground ?? accent.opacity(0.15))
            .overlay {
                if differentiate || contrast == .increased {
                    shape.strokeBorder(accent, lineWidth: 2)
                }
            }
            .matchedGeometryEffect(id: "selection", in: highlight)
            .transition(.identity)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    #if os(macOS) || os(iOS)
    private func move(from value: Value, by offset: Int) -> KeyPress.Result {
        guard isEnabled, let index = options.firstIndex(where: { $0.id == value }),
              options.indices.contains(index + offset) else { return .ignored }
        let next = options[index + offset].id
        select(next, enabled: isEnabled)
        focusedValue = next
        return .handled
    }
    #endif

    func select(_ value: Value, enabled: Bool) {
        guard enabled, selection != value, options.contains(where: { $0.id == value }) else { return }
        selection = value
        guard feedbackEnabled, selection == value else { return }
        #if os(macOS)
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        #else
        HapticFeedback.selection()
        #endif
    }
}
