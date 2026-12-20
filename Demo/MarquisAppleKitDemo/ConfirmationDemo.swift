import AppDesignComponents
import SwiftUI

struct ConfirmationDemo: View {
    let isThumbnail: Bool

    @State private var state: SlideToConfirm.State = .ready
    @State private var balance = ConfirmationDemo.startingBalance
    @State private var banner: StatusBanner?

    private static let startingBalance = Decimal(24.50)
    private static let transfer = Decimal(5)
    private let currency = Decimal.FormatStyle.Currency(code: "USD")

    var body: some View {
        if isThumbnail {
            transferCard
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Move to savings")
                            .font(.title2.bold())
                        Text("Transfer \(Self.transfer.formatted(currency)) to your savings balance.")
                            .foregroundStyle(.secondary)
                    }

                    transferCard

                    Button("Reset", systemImage: "arrow.counterclockwise", action: reset)
                        .disabled(state != .succeeded)
                }
                .frame(maxWidth: 460, alignment: .leading)
                .padding(20)
                .frame(maxWidth: .infinity)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .statusBanner(banner)
            .task(id: state) {
                do {
                    switch state {
                    case .submitting:
                        try await Task.sleep(for: .milliseconds(1_200))
                        try Task.checkCancellation()
                        finishTransfer()
                    case .succeeded:
                        try await Task.sleep(for: .seconds(3))
                        try Task.checkCancellation()
                        banner = nil
                    case .ready, .failed:
                        break
                    }
                } catch {
                    // Leaving the example or resetting cancels its pending updates.
                }
            }
        }
    }

    private var transferCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                Text("Savings balance")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)

                RollingNumber(balance) {
                    Text($0, format: currency)
                }
                .font(.largeTitle.weight(.bold))
                .accessibilityLabel(Text("Savings balance"))
                .accessibilityValue(Text(balance, format: currency))

                SlideToConfirm(
                    Text("Slide to save"),
                    submittingTitle: Text("Saving…"),
                    successTitle: Text("Saved"),
                    retryTitle: Text("Slide to retry"),
                    state: $state
                ) {
                    banner = StatusBanner(
                        title: String(localized: "Saving…"),
                        message: String(localized: "Updating your savings balance"),
                        systemImage: "arrow.triangle.2.circlepath"
                    )
                }
            }
        }
    }

    private func finishTransfer() {
        balance += Self.transfer
        state = .succeeded
        banner = StatusBanner(
            title: String(localized: "Transfer complete"),
            message: String(localized: "Added to savings"),
            systemImage: "checkmark.circle.fill",
            trailing: Self.transfer.formatted(currency.sign(strategy: .always())),
            tint: .green
        )
    }

    private func reset() {
        balance = Self.startingBalance
        banner = nil
        state = .ready
    }
}
