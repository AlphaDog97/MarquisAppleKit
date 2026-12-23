import AppDesignComponents
import SwiftUI

struct ArcWheelPickerDemo: View {
    let isThumbnail: Bool
    @State private var country = "France"
    @State private var count = 12

    private let countries = [
        Country("🇦🇹", "Austria"), Country("🇩🇰", "Denmark"),
        Country("🇫🇮", "Finland"), Country("🇫🇷", "France"),
        Country("🇩🇪", "Germany"), Country("🇮🇹", "Italy"),
        Country("🇯🇵", "Japan"), Country("🇳🇱", "Netherlands"),
        Country("🇳🇴", "Norway"), Country("🇵🇱", "Poland"),
        Country("🇸🇪", "Sweden"), Country("🇨🇭", "Switzerland")
    ]

    var body: some View {
        VStack(spacing: 20) {
            if !isThumbnail {
                Picker("Options", selection: optionCount) {
                    ForEach([2, 3, 4, 5, countries.count], id: \.self) { value in
                        Text("\(value)")
                    }
                }
                .pickerStyle(.segmented)
            }
            ArcWheelPicker(Array(countries.prefix(count)), selection: $country, initiallyExpanded: true) { item in
                HStack(spacing: 12) {
                    Text(item.flag).font(.title2).accessibilityHidden(true)
                    Text(item.id)
                }
            }
            .id(count)
        }
        .frame(maxWidth: 320)
        .padding(.horizontal, isThumbnail ? 0 : 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemGroupedBackground))
        .allowsHitTesting(!isThumbnail)
    }

    private var optionCount: Binding<Int> {
        Binding(get: { count }, set: { newCount in
            if !countries.prefix(newCount).contains(where: { $0.id == country }) {
                country = countries[newCount - 1].id
            }
            count = newCount
        })
    }

    private struct Country: Identifiable {
        let flag: String
        let id: String

        init(_ flag: String, _ name: String) {
            self.flag = flag
            self.id = name
        }
    }
}
