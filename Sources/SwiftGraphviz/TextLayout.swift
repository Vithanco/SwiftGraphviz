//
//  TextLayout.swift
//  SwiftGraphviz
//

import GraphvizBridge

/// The width of one line of label text in points, or `nil` to leave it to Graphviz.
public typealias GVLabelWidth = @Sendable (_ text: String, _ fontName: String, _ fontSize: Double) -> Double?

/// Measures labels for layout, in place of Graphviz's built-in widths for a few
/// common fonts. Applies to `gblGVContext`; like it, not to be changed during a layout.
public nonisolated(unsafe) var measureLabelWidth: GVLabelWidth? {
    didSet { setTextLayout(gblGVContext, measureLabelWidth == nil ? nil : layOutText) }
}

private func layOutText(
    span: UnsafeMutablePointer<textspan_t>?, fontPath _: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?
) -> Bool {
    guard let span, let text = span.pointee.str, let font = span.pointee.font, let fontName = font.pointee.name,
        let width = measureLabelWidth?(String(cString: text), String(cString: fontName), font.pointee.size)
    else { return false }
    span.pointee.size = pointf(x: width, y: font.pointee.size * lineSpacing())
    return true
}
