//
//  WithLayoutTests.swift
//  SwiftGraphvizTests
//
//  DOT in, a laid-out graph and Graphviz's own words out.
//

import Testing
import GraphvizBridge
import SwiftGraphviz

extension GraphvizTests {

    @Suite("withLayout")
    struct WithLayout {

        private func messages(_ dot: String, engine: GVLayoutEngine = .dot) throws -> [String] {
            try withLayout(of: dot, engine: engine) { _ in }.messages
        }

        @Test func theGraphIsLaidOut() throws {
            let (size, messages) = try withLayout(of: "digraph { a -> b [label=x]; }") { GVRect(box: gd_bb($0)).size }
            #expect(size.width > 0)
            #expect(size.height > 0)
            #expect(messages.isEmpty)
        }

        @Test(arguments: GVLayoutEngine.allCases.filter { $0 != .nop && $0 != .nop2 })
        func everyEngineLaysOut(engine: GVLayoutEngine) throws {
            let width = try withLayout(of: "graph { a -- b; }", engine: engine) { GVRect(box: gd_bb($0)).size.width }
            #expect(width.result > 0)
        }

        @Test func invalidDOTSaysWhere() {
            #expect(throws: GraphvizError.invalidDOT("syntax error in line 2 near ';'")) {
                try withLayout(of: "digraph {\n a -> ;\n}") { _ in }
            }
        }

        @Test func emptyDOTIsInvalid() {
            #expect(throws: GraphvizError.self) { try withLayout(of: "") { _ in } }
        }

        /// Graphviz calls this a success, so the message is the only sign of it.
        @Test func anEngineThatGivesUpSaysWhy() throws {
            #expect(
                try messages("graph G { a -- b; }", engine: .nop) == [
                    "node a in graph G has no position\nas required by the -n flag"
                ])
        }

        @Test func eachWarningIsOneMessage() throws {
            #expect(
                try messages("digraph { a [shape=blob]; a -> b [arrowhead=blob]; }") == [
                    "using box for unknown shape blob", "Arrow type \"blob\" unknown - ignoring",
                ])
        }

        /// Graphviz sends "in label of node a" as a message of its own.
        @Test func aContinuationBelongsToTheMessageBeforeIt() throws {
            let all = try messages("digraph { a [label=<<b>x</b>>]; }")
            #expect(all.count == 1)
            #expect(try #require(all.first).hasSuffix("\nin label of node a"))
        }

        @Test func anErrorFromTheClosureIsPassedOn() {
            #expect(throws: GraphvizError.noPath) {
                try withLayout(of: "digraph { a }") { _ throws(GraphvizError) in throw .noPath }
            }
        }

        @Test func layoutsMayBeNested() throws {
            let outer = try withLayout(of: "digraph { a [shape=outer]; }") { _ throws(GraphvizError) in
                try withLayout(of: "digraph { a [shape=inner]; }") { _ in }.messages
            }
            #expect(outer.result == ["using box for unknown shape inner"])
            #expect(outer.messages == ["using box for unknown shape outer"])
        }

        @Test func enginesAreFoundByName() {
            #expect(GVLayoutEngine.allCases.allSatisfy { GVLayoutEngine(graphvizName: $0.graphvizName) == $0 })
            #expect(GVLayoutEngine(graphvizName: "blob") == nil)
        }
    }
}
