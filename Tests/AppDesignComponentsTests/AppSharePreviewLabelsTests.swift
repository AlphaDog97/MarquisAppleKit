import SwiftUI
import Testing
@testable import AppDesignComponents

@Test("Share preview labels expose stable defaults")
func sharePreviewLabelDefaults() {
    let labels = AppSharePreviewLabels()

    #expect(labels.share == "Share")
    #expect(labels.save == "Save")
    #expect(labels.confirm == "OK")
}

@Test("Share preview labels accept app-localized copy")
func sharePreviewLocalizedLabels() {
    let labels = AppSharePreviewLabels(
        title: "分享预览",
        share: "分享",
        save: "保存",
        saved: "已保存到照片",
        confirm: "确认",
        renderFailed: "生成图片失败",
        photoAccessDenied: "需要照片权限",
        saveFailed: "保存失败"
    )

    #expect(labels.title == "分享预览")
    #expect(labels.share == "分享")
    #expect(labels.save == "保存")
    #expect(labels.message(for: .saved) == "已保存到照片")
    #expect(labels.message(for: .renderFailed) == "生成图片失败")
    #expect(labels.message(for: .photoAccessDenied) == "需要照片权限")
    #expect(labels.message(for: .saveFailed) == "保存失败")
}

#if canImport(UIKit) && canImport(Photos)
@Test("Both preview initializers deliver each result once, including repeated saves")
@MainActor
func sharePreviewFeedbackHandler() {
    let brand = AppSharePreviewBrand(name: "Example")
    let events: [AppSharePreviewFeedback] = [.renderFailed, .photoAccessDenied, .saveFailed, .saved, .saved]
    var plainResults: [AppSharePreviewFeedback] = []
    var customResults: [AppSharePreviewFeedback] = []

    let plain = AppSharePreviewSheet(brand: brand, accent: .blue, contentWidth: 320) {
        Text("Example")
    }
    .onFeedback { plainResults.append($0) }
    let custom = AppSharePreviewSheet(
        brand: brand, accent: .blue, contentWidth: 320, background: { Color.white }
    ) {
        Text("Example")
    }
    .onFeedback { customResults.append($0) }

    for event in events {
        plain.presentFeedback(event)
        custom.presentFeedback(event)
    }
    #expect(plainResults == events)
    #expect(customResults == events)
}
#endif
