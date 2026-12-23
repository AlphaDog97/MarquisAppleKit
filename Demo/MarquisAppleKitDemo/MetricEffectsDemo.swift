import AppDesignComponents
import SwiftUI

struct MetricEffectsDemo: View {
    enum Effect {
        case barChart, segmentedProgress, zoneGauge
    }

    let effect: Effect
    let isThumbnail: Bool
    let isVisible: Bool

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selectedHour: String?
    @State private var moisture = 0.18
    @State private var heartRate = 171.0

    private let accent = Color(red: 1, green: 0.35, blue: 0.13)
    private let zoneThresholds = [110, 135, 165, 180]

    var body: some View {
        let play = isThumbnail && isVisible && scenePhase == .active && !reduceMotion
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 12) {
                switch effect {
                case .barChart:
                    sleep
                case .segmentedProgress:
                    plant
                case .zoneGauge:
                    workout
                }
            }
            .frame(maxWidth: .infinity, minHeight: 266, alignment: .topLeading)
            .padding(20)
            .background(Color(red: 0.082, green: 0.075, blue: 0.086), in: .rect(cornerRadius: 25))
            .environment(\.colorScheme, .dark)

            if !isThumbnail {
                controls
            }
        }
        .frame(maxWidth: 340)
        .task(id: play) {
            guard play else { return }
            var step = 0
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .milliseconds(1_250))
                    try Task.checkCancellation()
                } catch {
                    return
                }
                switch effect {
                case .barChart:
                    selectedHour = ["4:40 am", "1:10 am", "3:10 am"][step]
                case .segmentedProgress:
                    moisture = [0.64, 0.42, 0.18][step]
                case .zoneGauge:
                    heartRate = [159, 184, 171][step]
                }
                step = (step + 1) % 3
            }
        }
    }

    @ViewBuilder
    private var sleep: some View {
        let minutes = Self.sleepSamples.reduce(0) { $0 + $1.minutes }
        Text("Last night").foregroundStyle(.secondary)
        Text("Slept \(minutes / 60)h \(minutes % 60)m")
            .font(.title.bold())
        Text("Deepest at 3:10 am")
            .foregroundStyle(.secondary)

        Spacer(minLength: 0)
        SelectableBarChart(
            samples: Self.sleepSamples,
            selection: $selectedHour,
            tint: accent,
            barAnimation: .onAppear,
            value: { Double($0.minutes) },
            label: { Text("\($0.id) · \($0.stage) \($0.minutes)m") }
        )
        .frame(height: 132)
    }

    @ViewBuilder
    private var plant: some View {
        let needsWater = moisture < 0.35
        Text("Living room").foregroundStyle(.secondary)
        Text(needsWater ? "Fern is thirsty." : "Fern is happy.")
            .font(.largeTitle.bold())
        HStack(spacing: 5) {
            Text("Soil moisture")
            RollingNumber(moisture) { Text($0, format: .percent.precision(.fractionLength(0))) }
        }
        .foregroundStyle(.secondary)
        SegmentedProgressBar(
            progress: moisture,
            segments: 24,
            tint: accent,
            thresholds: [0.35: .yellow, 0.5: .mint]
        )
        .frame(height: 25)
        .accessibilityLabel("Soil moisture")
        Spacer(minLength: 8)
        Button {
            moisture = 0.64
        } label: {
            Text(needsWater ? "Water now" : "Watered")
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(needsWater ? accent : .white.opacity(0.1), in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!needsWater)
    }

    @ViewBuilder
    private var workout: some View {
        Text("Heart rate").foregroundStyle(.secondary)
        Spacer(minLength: 0)
        IntensityZoneGauge(value: Int(heartRate), unit: Text("BPM"), thresholds: zoneThresholds, tint: accent)
    }

    @ViewBuilder
    private var controls: some View {
        switch effect {
        case .barChart:
            Text("Tap a bar or drag across the chart to explore sleep stages.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        case .segmentedProgress:
            Slider(value: $moisture, in: 0...1, step: 0.01) {
                Text("Soil moisture")
            }
            .accessibilityValue(Text(moisture, format: .percent))
        case .zoneGauge:
            Slider(value: $heartRate, in: 80...195, step: 1) {
                Text("Heart rate")
            }
            .accessibilityValue(Text("\(Int(heartRate)) BPM"))
        }
    }

    private struct SleepSample: Identifiable {
        let id: String
        let stage: String
        let minutes: Int
    }

    private static let sleepSamples = [
        SleepSample(id: "12:05 am", stage: "Light", minutes: 21),
        SleepSample(id: "12:40 am", stage: "REM", minutes: 27),
        SleepSample(id: "1:10 am", stage: "Light", minutes: 22),
        SleepSample(id: "1:40 am", stage: "Deep", minutes: 38),
        SleepSample(id: "2:20 am", stage: "REM", minutes: 28),
        SleepSample(id: "3:10 am", stage: "Deep", minutes: 42),
        SleepSample(id: "3:55 am", stage: "Light", minutes: 22),
        SleepSample(id: "4:20 am", stage: "REM", minutes: 16),
        SleepSample(id: "4:40 am", stage: "REM", minutes: 31),
        SleepSample(id: "5:15 am", stage: "Deep", minutes: 30),
        SleepSample(id: "5:50 am", stage: "Light", minutes: 20),
        SleepSample(id: "6:15 am", stage: "REM", minutes: 25),
        SleepSample(id: "6:45 am", stage: "Light", minutes: 15)
    ]
}
