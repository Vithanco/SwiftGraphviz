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

        private static func labelSize(font: String) throws -> GVSize {
            try withLayout("digraph G { a -> b [label=\"x\", fontname=\"\(font)\"]; }") { g in
                let size = try #require(ed_label(try edge(g, "a", "b"))).pointee.space
                return GVSize(width: size.x, height: size.y)
            }
        }

        /// Knows one font, in which every text is 200 x 30.
        private static func measureLabels() {
            setTextLayout(gblGVContext) { span, _ in
                guard let span, let name = span.pointee.font.pointee.name, String(cString: name) == "Mine" else {
                    return false
                }
                span.pointee.size = pointf(x: 200, y: 30)
                return true
            }
        }

        @Test func aLabelGetsTheSizeTheCallerGivesIt() throws {
            let builtin = try Self.labelSize(font: "Mine")
            Self.measureLabels()
            defer { setTextLayout(gblGVContext, nil) }

            let measured = try Self.labelSize(font: "Mine")

            // Graphviz adds the same margin to either size.
            #expect(measured.width - builtin.width > 180)
            #expect(isClose(measured.height, 30, tolerance: 4))
        }

        @Test func aFontTheCallerDeclinesIsLeftToGraphviz() throws {
            let builtin = try Self.labelSize(font: "Helvetica")
            Self.measureLabels()
            defer { setTextLayout(gblGVContext, nil) }

            #expect(try Self.labelSize(font: "Helvetica") == builtin)
        }

        @Test func withoutACallerGraphvizMeasuresAgain() throws {
            let builtin = try Self.labelSize(font: "Mine")
            Self.measureLabels()
            setTextLayout(gblGVContext, nil)

            #expect(try Self.labelSize(font: "Mine") == builtin)
        }
    }
}
