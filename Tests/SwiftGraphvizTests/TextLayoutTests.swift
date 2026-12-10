//
//  TextLayoutTests.swift
//  SwiftGraphvizTests
//
//  Labels measured by the caller instead of Graphviz's built-in font tables.
//

import Testing
import GraphvizBridge
@testable import SwiftGraphviz

extension GraphvizTests {

    @Suite("text layout")
    struct TextLayout {

        private func labelSize(_ text: String = "x", font: String = "Mine", size: Double = 10) throws -> GVSize {
            let label = "label=\"\(text)\", fontname=\"\(font)\", fontsize=\(size)"
            return try withLayout("digraph G { a -> b [\(label)]; }") { g in
                let space = try #require(ed_label(try edge(g, "a", "b"))).pointee.space
                return GVSize(width: space.x, height: space.y)
            }
        }

        @Test func aLabelGetsTheWidthTheCallerGivesItAndGraphvizsHeight() throws {
            let builtin = try labelSize()
            defer { measureLabelWidth = nil }

            measureLabelWidth = { _, _, _ in 250 }

            #expect(try labelSize() == GVSize(width: 250, height: builtin.height))
        }

        @Test func theCallerIsToldTheTextAndItsFont() throws {
            defer { measureLabelWidth = nil }

            measureLabelWidth = { text, fontName, fontSize in
                text == "größer" && fontName == "Mine" && fontSize == 17 ? 400 : nil
            }

            #expect(try labelSize("größer", size: 17).width == 400)
        }

        @Test func eachLineIsMeasuredOnItsOwn() throws {
            defer { measureLabelWidth = nil }

            measureLabelWidth = { text, _, _ in text == "wide" ? 300 : 10 }

            #expect(try labelSize("wide\\nx").width == 300)
        }

        @Test func aLabelTheCallerDeclinesIsLeftToGraphviz() throws {
            let builtin = try labelSize()
            defer { measureLabelWidth = nil }

            measureLabelWidth = { _, _, _ in nil }

            #expect(try labelSize() == builtin)
        }

        @Test func withoutACallerGraphvizMeasuresAgain() throws {
            let builtin = try labelSize()

            measureLabelWidth = { _, _, _ in 300 }
            measureLabelWidth = nil

            #expect(try labelSize() == builtin)
        }
    }
}
