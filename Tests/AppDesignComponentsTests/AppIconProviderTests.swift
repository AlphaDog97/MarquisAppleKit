import SwiftUI
import Testing
@testable import AppDesignComponents

@MainActor
struct AppIconProviderTests {
    @Test
    func defaultProviderUsesTheRequestedSystemSymbol() {
        let image = EnvironmentValues().appIconProvider("calendar", 22)
        #expect(image == Image(systemName: "calendar"))
    }

    #if os(iOS)
    @MainActor
    private final class Requests {
        var sizes: [String: CGFloat] = [:]

        func record(_ name: String, size: CGFloat) -> Image {
            sizes[name] = size
            return Image(systemName: "star.fill")
        }
    }

    @Test
    func nearestProviderWinsAndReceivesScaledComponentSizes() {
        let outer = Requests()
        let inner = Requests()
        let content = VStack {
            SettingsRow(systemImage: "calendar", title: "Date")
            PrimaryButton("Add", systemImage: "plus") {}
                .appIconProvider { inner.record($0, size: $1) }
        }
        .dynamicTypeSize(.large)
        .frame(width: 320)
        .appIconProvider { outer.record($0, size: $1) }

        let rendered = ImageRenderer(content: content).uiImage
        #expect(rendered != nil)
        #expect(outer.sizes == ["calendar": 22])
        #expect(inner.sizes == ["plus": 20])
    }

    @Test
    func embeddedControlsUseTheProviderForNavigationAndActions() {
        let date = Requests()
        let controls = Requests()
        let content = VStack {
            AppDatePicker(beginDate: .constant(nil), endDate: .constant(nil), isDateRange: .constant(false))
                .appIconProvider { date.record($0, size: $1) }
            AppClockTimePickerField(title: "Time", selection: .constant(.now))
            SlideToConfirm(
                Text("Slide"), submittingTitle: Text("Submitting"),
                successTitle: Text("Done"), retryTitle: Text("Retry"),
                state: .constant(.succeeded)
            ) {}
            AppSharePreviewActionBar(
                accent: .blue, labels: .init(), isSaving: false, showsSaveAction: true,
                onShare: {}, onSave: {}
            )
        }
        .frame(width: 360)
        .appIconProvider { controls.record($0, size: $1) }

        let rendered = ImageRenderer(content: content).uiImage
        #expect(rendered != nil)
        #expect(date.sizes["chevron.backward"] == 22)
        #expect(date.sizes["chevron.forward"] == 22)
        #expect(date.sizes["chevron.down"] == 16)
        #expect(controls.sizes["chevron.down"] == 16)
        #expect(controls.sizes["checkmark"] == 24)
        #expect(controls.sizes["arrow.down.to.line.compact"] == 22)
    }

    @Test
    func exportUsesTheSameProviderAsThePreview() {
        let requests = Requests()
        let image = AppSharePreviewImageRenderer.render(
            content: AppIcon(systemName: "photo", size: 28),
            width: 160, colorScheme: .light, locale: Locale(identifier: "en"),
            appTheme: .default, iconProvider: { requests.record($0, size: $1) }, scale: 1
        )
        #expect(image != nil)
        #expect(requests.sizes == ["photo": 28])
    }
    #endif
}
