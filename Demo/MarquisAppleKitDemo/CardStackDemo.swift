import AppDesignComponents
import SwiftUI

struct CardStackDemo: View {
    let isThumbnail: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Namespace private var cardMotion
    @State private var layout: LayoutMode = .stack
    @State private var selectedID: Activity.ID? = .cycling

    private var selectedActivity: Activity? {
        Self.activities.first { $0.id == selectedID }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !isThumbnail {
                Text("Weekly distance goals")
                    .font(.title2.bold())

                Picker("Card layout", selection: $layout) {
                    Text("Stack").tag(LayoutMode.stack)
                    Text("Wheel").tag(LayoutMode.wheel)
                    Text("Ring").tag(LayoutMode.ring)
                    Text("Slant").tag(LayoutMode.slant)
                }
                .pickerStyle(.segmented)
            }

            Group {
                switch isThumbnail ? LayoutMode.slant : layout {
                case .stack:
                    stack
                case .wheel:
                    wheel
                case .ring:
                    ring
                case .slant:
                    slant
                }
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.38), value: layout)
    }

    private var stack: some View {
        ExpandableCardStack(Self.activities, expandedID: $selectedID, background: \.color) { activity in
            goalHeading(activity)
        } detail: { activity in
            goalProgress(activity)
        }
        .foregroundStyle(.black)
        .transition(.opacity)
    }

    private var wheel: some View {
        VStack(spacing: 12) {
            if let selectedActivity {
                goalProgress(selectedActivity)
                    .foregroundStyle(.black)
                    .padding(16)
                    .background(selectedActivity.color, in: .rect(cornerRadius: 20))
            } else {
                Text("Choose a goal to see its progress.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
            }

            WheelCardPicker(
                Self.activities,
                selection: $selectedID,
                accessibilityLabel: Text("Distance goal"),
                optionLabel: { Text($0.name) }
            ) { activity in
                goalHeading(activity)
            }
        }
        .transition(.opacity)
    }

    private var ring: some View {
        RingCardPicker(
            Self.activities,
            selection: $selectedID,
            accessibilityLabel: Text("Distance goal"),
            optionLabel: { activity in
                Text("\(activity.name), \(activity.distance) of \(activity.goal) km")
            }
        ) { activity in
            let shape = RoundedRectangle(cornerRadius: 22)

            VStack(alignment: .leading, spacing: 12) {
                goalHeading(activity, showsIcon: false)

                Image(systemName: activity.symbol)
                    .font(.system(size: 58, weight: .medium))
                    .frame(maxWidth: .infinity, minHeight: 106)
                    .background(.white.opacity(0.24), in: .rect(cornerRadius: 15))
                    .accessibilityHidden(true)

                goalProgress(activity, showsDots: false)

                goalProgressBar(activity)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 264, alignment: .topLeading)
            .foregroundStyle(.black)
            .background(activity.color, in: shape)
            .overlay {
                shape.strokeBorder(.black.opacity(selectedID == activity.id ? 0.30 : 0.12))
                    .allowsHitTesting(false)
            }
        }
        .transition(.opacity)
    }

    private var slant: some View {
        let detailLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))

        return SlantCardStack(Self.activities, expandedID: $selectedID, background: \.color) { activity in
            goalHeading(activity, showsIcon: activity.id != selectedID)
        } detail: { activity in
            VStack(alignment: .leading, spacing: 12) {
                detailLayout {
                    goalProgress(activity, showsDots: false)

                    Image(systemName: activity.symbol)
                        .font(.system(size: 52, weight: .medium))
                        .frame(width: 90, height: 80)
                        .background(.white.opacity(0.24), in: .rect(cornerRadius: 15))
                        .accessibilityHidden(true)
                }

                goalProgressBar(activity)
            }
        }
        .foregroundStyle(.black)
        .transition(.opacity)
    }

    private func goalHeading(_ activity: Activity, showsIcon: Bool = true) -> some View {
        HStack(spacing: 8) {
            if showsIcon {
                Image(systemName: activity.symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.black)
                    .frame(width: 32, height: 32)
                    .background(activity.color, in: .rect(cornerRadius: 8))
                    .accessibilityHidden(true)
            }

            Text(activity.name)
                .font(.headline)
        }
        .matchedGeometryEffect(id: MotionID.heading(activity.id), in: cardMotion, properties: .position)
    }

    private func goalProgress(_ activity: Activity, showsDots: Bool = true) -> some View {
        Group {
            if showsDots {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        goalDistance(activity)
                        Spacer(minLength: 12)
                        dotProgress(activity)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        goalDistance(activity)
                        dotProgress(activity)
                    }
                }
            } else {
                goalDistance(activity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .matchedGeometryEffect(id: MotionID.progress(activity.id), in: cardMotion, properties: .position)
        .accessibilityElement(children: .combine)
    }

    private func goalDistance(_ activity: Activity) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            RollingNumber(activity.distance) { Text("\($0) km") }
                .font(.title.bold())
            Text("Goal: \(activity.goal) km")
                .font(.subheadline)
        }
    }

    private func goalProgressBar(_ activity: Activity) -> some View {
        ProgressView(value: Double(activity.distance), total: Double(activity.goal))
            .tint(.black)
            .accessibilityHidden(true)
    }

    private func dotProgress(_ activity: Activity) -> some View {
        Canvas { context, _ in
            let filledCount = Int((40 * Double(activity.distance) / Double(activity.goal)).rounded())
            for index in 0..<40 {
                let dot = CGRect(x: (index % 8) * 10, y: (index / 8) * 10, width: 7, height: 7)
                let color = Color.black.opacity(index < filledCount ? 0.75 : 0.18)
                context.fill(Path(ellipseIn: dot), with: .color(color))
            }
        }
        .frame(width: 77, height: 47)
        .accessibilityHidden(true)
    }

    private enum LayoutMode: Hashable {
        case stack
        case wheel
        case ring
        case slant
    }

    private enum MotionID: Hashable {
        case heading(Activity.ID)
        case progress(Activity.ID)
    }

    private struct Activity: Identifiable {
        enum ID { case hiking, cycling, running, swimming }

        let id: ID
        let name: String
        let symbol: String
        let distance: Int
        let goal: Int
        let color: Color
    }

    private static let activities = [
        Activity(id: .hiking, name: "Hiking", symbol: "figure.hiking", distance: 8, goal: 15,
                 color: Color(red: 0.78, green: 0.91, blue: 0.64)),
        Activity(id: .cycling, name: "Cycling", symbol: "bicycle", distance: 34, goal: 50,
                 color: Color(red: 1, green: 0.79, blue: 0.49)),
        Activity(id: .running, name: "Running", symbol: "figure.run", distance: 6, goal: 10,
                 color: Color(red: 0.83, green: 0.78, blue: 0.99)),
        Activity(id: .swimming, name: "Swimming", symbol: "figure.pool.swim", distance: 1, goal: 3,
                 color: Color(red: 0.62, green: 0.85, blue: 0.97))
    ]
}
