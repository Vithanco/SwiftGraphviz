//
//  MessageTests.swift
//  SwiftGraphvizTests
//
//  Graphviz's warnings and errors, handed to the caller instead of stderr.
//

import Testing
import GraphvizBridge
@testable import SwiftGraphviz

extension GraphvizTests {

    @Suite("messages")
    struct Messages {

        private func messages(_ dot: String, engine: String = "dot") -> [GVMessage] {
            collectingMessages {
                guard let graph = agmemread(dot) else { return }
                if gvLayout(gblGVContext, graph, engine) == 0 { gvFreeLayout(gblGVContext, graph) }
                agclose(graph)
            }.messages
        }

        @Test func aCleanLayoutSaysNothing() {
            #expect(messages("digraph { a -> b [label=x]; }").isEmpty)
        }

        @Test func aSyntaxErrorSaysWhere() {
            #expect(
                messages("digraph {\n a -> ;\n}") == [GVMessage(severity: .error, text: "syntax error in line 2 near ';'")])
        }

        @Test func eachWarningIsOneMessage() {
            #expect(
                messages("digraph { a [shape=blob]; a -> b [arrowhead=blob]; }") == [
                    GVMessage(severity: .warning, text: "using box for unknown shape blob"),
                    GVMessage(severity: .warning, text: "Arrow type \"blob\" unknown - ignoring"),
                ])
        }

        /// Graphviz sends "in label of node a" as a message of its own.
        @Test func aContinuationBelongsToTheMessageBeforeIt() throws {
            let all = messages("digraph { a [label=<<b>x</b>>]; }")
            #expect(all.count == 1)
            #expect(try #require(all.first).text.hasSuffix("\nin label of node a"))
        }

        @Test func theResultIsHandedOn() {
            #expect(collectingMessages { 42 }.result == 42)
        }

        @Test func anErrorKeepsItsTypeAndEndsTheCollection() {
            struct Stop: Error, Equatable {}
            func failing() throws(Stop) { throw Stop() }

            let outer = collectingMessages { () -> Stop? in
                do throws(Stop) {
                    _ = try collectingMessages { () throws(Stop) in try failing() }
                    return nil
                } catch {
                    _ = agmemread("digraph { b -> ; }")
                    return error
                }
            }
            #expect(outer.result == Stop())
            #expect(outer.messages.count == 1)
        }

        @Test func anInnerCollectionKeepsItsMessagesToItself() {
            let outer = collectingMessages {
                let inner = messages("digraph { a [shape=inner]; }")
                return inner + messages("digraph { a -> ; }")
            }
            #expect(outer.result.count == 2)
            #expect(outer.messages.isEmpty)

            let after = collectingMessages { () -> Void in
                _ = messages("digraph { a [shape=inner]; }")
                _ = agmemread("digraph { b -> ; }")
            }.messages
            #expect(after == [GVMessage(severity: .error, text: "syntax error in line 1 near ';'")])
        }
    }
}
