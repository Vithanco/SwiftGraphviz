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

        @Test func aLabelGetsTheSizeTheCallerGivesIt() throws {
            defer { measureLabel = nil }
            let size = GVSize(width: 250, height: 70)

            measureLabel = { _, _, _ in size }

            #expect(try labelSize() == size)
        }

        @Test func theCallerIsToldTheTextAndItsFont() throws {
            defer { measureLabel = nil }
            let size = GVSize(width: 400, height: 20)

            measureLabel = { text, fontName, fontSize in
                text == "größer" && fontName == "Mine" && fontSize == 17 ? size : nil
            }

            #expect(try labelSize("größer", size: 17) == size)
        }

        @Test func eachLineIsMeasuredOnItsOwn() throws {
            defer { measureLabel = nil }

            measureLabel = { text, _, _ in GVSize(width: text == "wide" ? 300 : 10, height: 20) }

            #expect(try labelSize("wide\\nx") == GVSize(width: 300, height: 40))
        }

        @Test func aLabelTheCallerDeclinesIsLeftToGraphviz() throws {
            let builtin = try labelSize()
            defer { measureLabel = nil }

            measureLabel = { _, _, _ in nil }

            #expect(try labelSize() == builtin)
        }

        @Test func withoutACallerGraphvizMeasuresAgain() throws {
            let builtin = try labelSize()

            measureLabel = { _, _, _ in GVSize(width: 300, height: 30) }
            measureLabel = nil

            #expect(try labelSize() == builtin)
        }
    }
}
