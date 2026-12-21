import AppDesignComponents
import SwiftUI

struct ArcWheelPickerDemo: View {
    let isThumbnail: Bool
    @State private var country = "France"

    private let countries = [
        Country("🇦🇹", "Austria"), Country("🇩🇰", "Denmark"),
        Country("🇫🇮", "Finland"), Country("🇫🇷", "France"),
        Country("🇩🇪", "Germany"), Country("🇮🇹", "Italy"),
        Country("🇯🇵", "Japan"), Country("🇳🇱", "Netherlands"),
        Country("🇳🇴", "Norway"), Country("🇵🇱", "Poland"),
        Country("🇸🇪", "Sweden"), Country("🇨🇭", "Switzerland")
    ]

    var body: some View {
        ArcWheelPicker(countries, selection: $country, initiallyExpanded: true) { item in
            HStack(spacing: 12) {
                Text(item.flag).font(.title2).accessibilityHidden(true)
                Text(item.id)
            }
        }
        .frame(maxWidth: 320)
        .padding(.horizontal, isThumbnail ? 0 : 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemGroupedBackground))
        .allowsHitTesting(!isThumbnail)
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
