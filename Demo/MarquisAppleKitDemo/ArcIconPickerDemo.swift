import AppDesignComponents
import SwiftUI

struct ArcIconPickerDemo: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selection: Pocket = .everyday

    private let currency = Decimal.FormatStyle.Currency(code: "USD")

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .trailing, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))

        CardContainer {
            layout {
                VStack(alignment: .leading, spacing: 6) {
                    selection.title
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                        .contentTransition(.opacity)
                        .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: selection)

                    RollingNumber(selection.balance) { amount in
                        Text(amount, format: currency)
                    }
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)

                ArcIconPicker(
                    items: Pocket.allCases,
                    selection: $selection,
                    accessibilityLabel: Text("Balance category"),
                    optionLabel: { Text("\($0.title), \($0.balance, format: currency)") }
                ) { pocket in
                    Image(systemName: pocket.symbol)
                }
            }
        }
    }

    private enum Pocket: CaseIterable, Identifiable {
        case travel, everyday, savings, gifts

        var id: Self { self }

        var title: Text {
            switch self {
            case .travel: Text("Travel fund")
            case .everyday: Text("Daily spending")
            case .savings: Text("Savings")
            case .gifts: Text("Gifts")
            }
        }

        var balance: Decimal {
            switch self {
            case .travel: 86
            case .everyday: 32.50
            case .savings: 148.25
            case .gifts: 12
            }
        }

        var symbol: String {
            switch self {
            case .travel: "airplane"
            case .everyday: "wallet.pass.fill"
            case .savings: "banknote.fill"
            case .gifts: "gift.fill"
            }
        }
    }
}
