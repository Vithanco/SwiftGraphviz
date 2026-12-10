//
//  Messages.swift
//  SwiftGraphviz
//

import GraphvizBridge

public struct GVMessage: Equatable, Sendable {
    public enum Severity: Sendable {
        case warning
        case error
    }

    public let severity: Severity
    public let text: String

    public init(severity: Severity, text: String) {
        self.severity = severity
        self.text = text
    }
}

/// Runs `body` and returns what Graphviz warned or complained about meanwhile,
/// which otherwise goes to stderr. Like every use of Graphviz, one at a time.
public func collectingMessages<R, E: Error>(
    _ body: () throws(E) -> R
) throws(E) -> (result: R, messages: [GVMessage]) {
    let outerFragments = messageFragments
    messageFragments = []
    let outer = agseterrf { fragment in
        if let fragment { messageFragments.append(String(cString: fragment)) }
        return 0
    }
    defer {
        _ = agseterrf(outer)
        messageFragments = outerFragments
    }
    let result = try body()
    return (result, assembled(messageFragments))
}

private nonisolated(unsafe) var messageFragments: [String] = []

/// A message arrives as "Warning" or "Error", then ": ", then its text in one or more parts.
private func assembled(_ fragments: [String]) -> [GVMessage] {
    var messages: [(severity: GVMessage.Severity, text: String)] = []
    for fragment in fragments {
        switch fragment {
        case "Warning": messages.append((.warning, ""))
        case "Error": messages.append((.error, ""))
        case ": " where messages.last?.text.isEmpty == true: continue
        default:
            if messages.isEmpty { messages.append((.error, "")) }
            messages[messages.count - 1].text += fragment
        }
    }
    return messages.map { GVMessage(severity: $0.severity, text: trimmingLastNewline($0.text)) }
}

private func trimmingLastNewline(_ text: String) -> String {
    text.hasSuffix("\n") ? String(text.dropLast()) : text
}
