import Foundation

public struct BodyMapConfiguration: Sendable {
    public enum Layout: Sendable {
        case horizontal
        case vertical
    }

    public let model: BodyMapModel
    public let morphology: BodyMapMorphology
    public let shader: BodyMapShaderConfiguration
    public let resources: BodyMapResourceConfiguration
    public let layout: Layout
    public let spacing: CGFloat

    public init(
        model: BodyMapModel = .male,
        morphology: BodyMapMorphology = .neutral,
        shader: BodyMapShaderConfiguration = .init(),
        resources: BodyMapResourceConfiguration? = nil,
        layout: Layout = .horizontal,
        spacing: CGFloat = 16
    ) {
        precondition(spacing.isFinite && spacing >= 0)
        self.layout = layout
        self.spacing = spacing
        self.model = model
        self.morphology = morphology
        self.shader = shader
        self.resources = resources ?? BodyMapResourceConfiguration(model: model)
    }
}
