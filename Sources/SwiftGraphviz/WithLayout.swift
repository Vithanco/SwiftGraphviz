//
//  WithLayout.swift
//  SwiftGraphviz
//

import GraphvizBridge

/// Lays out `dot` and hands the graph to `body`. The graph is freed afterwards,
/// so copy out what you need. Like every use of Graphviz, one at a time.
///
/// - Returns: what `body` returned, and Graphviz's warnings and errors. Some errors
///   leave the graph without a layout although Graphviz reports success.
public func withLayout<R>(
    of dot: String, engine: GVLayoutEngine = .dot, _ body: (GVGraph) throws(GraphvizError) -> R
) throws(GraphvizError) -> (result: R, messages: [String]) {
    let (parsed, parseMessages) = collectingMessages { agmemread(dot) }
    guard let graph = parsed else { throw .invalidDOT(reason(parseMessages)) }
    defer { agclose(graph) }

    let (status, layoutMessages) = collectingMessages { gvLayout(gblGVContext, graph, engine.graphvizName) }
    guard status == 0 else { throw .layoutFailed(reason(layoutMessages)) }
    defer { gvFreeLayout(gblGVContext, graph) }

    return (try body(graph), parseMessages + layoutMessages)
}

private func reason(_ messages: [String]) -> String {
    messages.isEmpty ? "Graphviz gave no reason" : messages.joined(separator: "; ")
}

private nonisolated(unsafe) var messageFragments: [String] = []

private func collectingMessages<R>(_ body: () -> R) -> (result: R, messages: [String]) {
    messageFragments = []
    let previous = agseterrf { fragment in
        if let fragment { messageFragments.append(String(cString: fragment)) }
        return 0
    }
    defer { _ = agseterrf(previous) }
    let result = body()
    return (result, assembled(messageFragments))
}

/// A message arrives as "Warning" or "Error", then ": ", then its text in one or more parts.
private func assembled(_ fragments: [String]) -> [String] {
    var messages: [String] = []
    for fragment in fragments {
        switch fragment {
        case "Warning", "Error": messages.append("")
        case ": " where messages.last?.isEmpty == true: continue
        default:
            if messages.isEmpty { messages.append("") }
            messages[messages.count - 1] += fragment
        }
    }
    return messages.map { $0.hasSuffix("\n") ? String($0.dropLast()) : $0 }
}
