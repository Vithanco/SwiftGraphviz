// GraphvizBridge is left out on purpose: none of this may need the C functions.
import Testing
import SwiftGraphviz

extension GraphvizTests {

    @Suite("traversal")
    struct Traversal {

        private func read<R>(_ dot: String, _ body: (GVGraph) -> R) throws -> R {
            try withLayout(of: dot) { graph in body(graph) }.result
        }

        @Test func nodesComeInTheOrderTheyWereDeclared() throws {
            #expect(try read("digraph { c; a; b -> a; }") { $0.nodes.map { $0.name } } == ["c", "a", "b"])
        }

        @Test func anEmptyGraphHasNothingToGoThrough() throws {
            let isEmpty = try read("digraph {}") { $0.nodes.isEmpty && $0.edges.isEmpty && $0.subgraphs.isEmpty }
            #expect(isEmpty)
        }

        @Test(arguments: ["digraph { a -> b; a -> c; c -> b; a -> b; d -> d; }", "graph { a -- b; a -- c; c -- b; a -- b; d -- d; }"])
        func eachEdgeComesOnceAndKnowsItsEnds(dot: String) throws {
            let ends = try read(dot) { $0.edges.map { $0.tail.name + $0.head.name } }
            #expect(ends.sorted() == ["ab", "ab", "ac", "cb", "dd"])
        }

        @Test func aSubgraphHasItsOwnElements() throws {
            let dot = "digraph G { a -> b; subgraph cluster_x { b -> c; subgraph cluster_y { c } } subgraph cluster_z { d } }"
            let names = try read(dot) { graph in
                graph.subgraphs.map { sub in
                    [sub.name] + sub.nodes.map { $0.name } + sub.edges.map { $0.tail.name + $0.head.name }
                        + sub.subgraphs.map { $0.name }
                }
            }
            #expect(names == [["cluster_x", "b", "c", "bc", "cluster_y"], ["cluster_z", "d"]])
            #expect(try read(dot) { $0.name } == "G")
        }

        @Test func attributesAreReadBack() throws {
            let dot = "digraph { edge [color=red]; a [shape=box]; a -> b [id=first]; b -> c; }"
            let edges = try read(dot) { $0.edges.map { [$0.get(.id), $0.get(.color), $0.get(.style)] } }
            #expect(edges == [["first", "red", ""], ["", "red", ""]])
            #expect(try read(dot) { $0.nodes.map { $0.get(.shape) } } == ["box", "", ""])
        }

        @Test(arguments: [("forward", true, false), ("back", false, true), ("both", true, true), ("none", false, false)])
        func anEdgeSaysWhichArrowsWereDrawn(dir: String, head: Bool, tail: Bool) throws {
            let drawn = try read("digraph { a -> b [dir=\(dir)]; }") { $0.edges.map { [$0.hasArrowHead, $0.hasArrowTail] } }
            #expect(drawn == [[head, tail]])
        }

        private static let pathless = "digraph { splines=none; a -> b; }"

        @Test func anEdgeWithoutAPathHasNoArrows() throws {
            let arrows = try read(Self.pathless) { graph in
                graph.edges.map { [$0.hasArrowHead, $0.hasArrowTail, $0.arrowHead != nil, $0.arrowTail != nil] }
            }
            #expect(arrows == [[false, false, false, false]])
        }

        @Test func anEdgeWithoutAPathHasNoLayout() {
            #expect(throws: GraphvizError.noPath) {
                try withLayout(of: Self.pathless) { graph throws(GraphvizError) in try EdgeLayout(gvEdge: graph.edges[0]) }
            }
        }
    }
}
