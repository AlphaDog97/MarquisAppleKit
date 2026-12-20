import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

struct BodyMapRenderer: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.bodyMapRenderingMode) private var renderingMode
    @Environment(\.bodyMapInitialPresentation) private var initialPresentation

    private let configuration: BodyMapConfiguration
    private let appearance: BodyMapAppearance
    private let animation: BodyMapAnimationConfiguration
    private let reveal: BodyMapRevealRequest?
    private let onRevealCompleted: ((UUID) -> Void)?
    private let onRegionTap: ((BodyMapRegionID) -> Void)?

#if canImport(UIKit)
    @State private var revealCompletion = BodyMapRevealCompletionState()
    @State private var preparedSides: Set<String> = []
    @State private var presentedSides: Set<String> = []
    @State private var preparedPreparationID: String?
    @State private var preparationGeneration = UUID()
#endif

    init(
        configuration: BodyMapConfiguration,
        appearance: BodyMapAppearance,
        animation: BodyMapAnimationConfiguration,
        reveal: BodyMapRevealRequest? = nil,
        onRevealCompleted: ((UUID) -> Void)? = nil,
        onRegionTap: ((BodyMapRegionID) -> Void)? = nil
    ) {
        self.configuration = configuration
        self.appearance = appearance
        self.animation = animation
        self.reveal = reveal
        self.onRevealCompleted = onRevealCompleted
        self.onRegionTap = onRegionTap
    }

    var body: some View {
        let layout = switch configuration.layout {
        case .horizontal: AnyLayout(HStackLayout(spacing: configuration.spacing))
        case .vertical: AnyLayout(VStackLayout(spacing: configuration.spacing))
        }

        return layout {
            ForEach(BodyMapAnatomySide.allCases, id: \.rawValue) { side in
                renderedSide(side)
            }
        }
        .background(appearance.backgroundColor)
#if canImport(UIKit)
        .task(id: preparationTaskID(for: .front)) {
            guard renderingMode == .automatic else { return }
            await prepare(.front, for: preparationID)
        }
        .task(id: preparationTaskID(for: .back)) {
            guard renderingMode == .automatic else { return }
            await prepare(.back, for: preparationID)
        }
#endif
        .animation(
            animation.enabled && !reduceMotion
                ? .easeInOut(duration: animation.transitionDuration)
                : nil,
            value: animationValues
        )
    }

    @ViewBuilder
    private func renderedSide(_ side: BodyMapAnatomySide) -> some View {
#if canImport(UIKit)
        if renderingMode == .automatic {
            stagedSide(side)
        } else {
            standardSide(side)
        }
#else
        standardSide(side)
#endif
    }

    private func standardSide(_ side: BodyMapAnatomySide) -> some View {
        BodyMapSideView(
            side: side,
            configuration: configuration,
            appearance: appearance,
            animation: animation,
            reveal: nil,
            onFirstFrameRendered: nil,
            onRevealCompleted: nil,
            onRegionTap: onRegionTap
        )
    }

#if canImport(UIKit)
    private var preparationID: String {
        let model = configuration.model == .male ? "male" : "female"
        return "\(configuration.resources.bundle.bundlePath)|\(model)"
    }

    private func preparationTaskID(for side: BodyMapAnatomySide) -> String {
        "\(preparationID)|\(side.rawValue)|\(renderingMode == .automatic)"
    }

    @ViewBuilder
    private func stagedSide(_ side: BodyMapAnatomySide) -> some View {
        let generation = preparationGeneration
        let isPresented = preparedPreparationID == preparationID
            && initialPresentation.isPresented(
                side: side.rawValue,
                presentedSides: presentedSides,
                sideCount: BodyMapAnatomySide.allCases.count
            )

        if preparedPreparationID == preparationID,
           preparedSides.contains(side.rawValue) {
            ZStack {
                if initialPresentation == .placeholder {
                    placeholder(side)
                        .opacity(isPresented ? 0 : 1)
                }

                BodyMapSideView(
                    side: side,
                    configuration: configuration,
                    appearance: appearance,
                    animation: animation,
                    reveal: reveal,
                    onFirstFrameRendered: {
                        presentMetalSurface(side, generation: generation)
                    },
                    onRevealCompleted: { id in
                        recordRevealCompletion(id: id, side: side)
                    },
                    onRegionTap: onRegionTap
                )
                .id(initialPresentation == .completeFrame ? generation : nil)
                .opacity(isPresented ? 1 : 0)
                .allowsHitTesting(initialPresentation == .placeholder || isPresented)
            }
        } else {
            if initialPresentation == .placeholder {
                placeholder(side)
            } else {
                Color.clear
                    .aspectRatio(309.014 / 800, contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }
        }
    }

    private func placeholder(_ side: BodyMapAnatomySide) -> some View {
        BodyMapSidePlaceholder(
            side: side,
            configuration: configuration,
            appearance: appearance
        )
    }

    @MainActor
    private func prepare(
        _ side: BodyMapAnatomySide,
        for id: String
    ) async {
        beginPreparationIfNeeded(for: id)
        let generation = preparationGeneration

        do {
            try await BodyMapMaskPrewarmer.prewarm(
                model: configuration.model,
                side: side,
                bundle: configuration.resources.bundle
            )
            guard !Task.isCancelled,
                  id == preparedPreparationID,
                  generation == preparationGeneration else { return }
            preparedSides.insert(side.rawValue)
        } catch {
            preconditionFailure(
                "Unable to prewarm BodyMap \(side.rawValue) masks: \(error)"
            )
        }
    }

    @MainActor
    private func beginPreparationIfNeeded(for id: String) {
        guard preparedPreparationID != id else { return }
        preparedPreparationID = id
        preparationGeneration = UUID()
        preparedSides = []
        presentedSides = []
        revealCompletion = BodyMapRevealCompletionState()
    }

    @MainActor
    private func presentMetalSurface(_ side: BodyMapAnatomySide, generation: UUID) {
        guard generation == preparationGeneration,
              !presentedSides.contains(side.rawValue) else { return }

        switch initialPresentation {
        case .placeholder:
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.20, extraBounce: 0)) {
                _ = presentedSides.insert(side.rawValue)
            }
        case .completeFrame:
            var transaction = Transaction(animation: nil)
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                _ = presentedSides.insert(side.rawValue)
            }
        }
    }

    private func recordRevealCompletion(
        id: UUID,
        side: BodyMapAnatomySide
    ) {
        guard reveal?.id == id else { return }

        var state = revealCompletion
        if state.id != id {
            state = BodyMapRevealCompletionState(id: id)
        }
        guard !state.notified else { return }

        state.completedSides.insert(side.rawValue)
        if state.completedSides.count == BodyMapAnatomySide.allCases.count {
            state.notified = true
        }
        revealCompletion = state

        if state.notified {
            onRevealCompleted?(id)
        }
    }
#endif

    private var animationValues: [Double] {
        appearance.regionStyles.flatMap { style in
            [
                style.fillOpacity,
                style.glow.opacity,
                style.shadow.opacity,
                style.revealFactor,
                style.isSelected ? 1 : 0
            ]
        }
    }
}

#if canImport(UIKit)
private struct BodyMapSidePlaceholder: View {
    let side: BodyMapAnatomySide
    let configuration: BodyMapConfiguration
    let appearance: BodyMapAppearance

    var body: some View {
        Image(uiImage: image)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .foregroundStyle(appearance.inactiveColor)
            .bodyMapMorphologyEffect(configuration.morphology)
            .accessibilityHidden(true)
            .aspectRatio(309.014 / 800, contentMode: .fit)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var image: UIImage {
        let name = BodyMapAnatomyAssetResolver.baseShapeAssetName(
            model: configuration.model,
            side: side
        )
        do {
            return try BodyMapStaticImageLoader().load(
                named: name,
                bundle: configuration.resources.bundle
            )
        } catch {
            preconditionFailure(
                "Unable to load BodyMap placeholder asset \(name): \(error)"
            )
        }
    }
}

private struct BodyMapRevealCompletionState {
    var id: UUID?
    var completedSides: Set<String> = []
    var notified = false
}
#endif
