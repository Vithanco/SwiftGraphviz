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
    public var text: String

    public init(severity: Severity, text: String) {
        self.severity = severity
        self.text = text
    }
}

/// Runs `body` and returns what Graphviz warned or complained about meanwhile,
/// which otherwise goes to stderr. Like every use of Graphviz, one at a time.
public func collectingMessages<R>(_ body: () -> R) -> (result: R, messages: [GVMessage]) {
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
    let result = body()
    return (result, assembled(messageFragments))
}

private nonisolated(unsafe) var messageFragments: [String] = []

/// A message arrives as "Warning" or "Error", then ": ", then its text in one or more parts.
private func assembled(_ fragments: [String]) -> [GVMessage] {
    var messages: [GVMessage] = []
    for fragment in fragments {
        switch fragment {
        case "Warning": messages.append(GVMessage(severity: .warning, text: ""))
        case "Error": messages.append(GVMessage(severity: .error, text: ""))
        case ": " where messages.last?.text.isEmpty == true: continue
        default:
            if messages.isEmpty { messages.append(GVMessage(severity: .error, text: "")) }
            messages[messages.count - 1].text += fragment
        }
    }
    return messages.map { GVMessage(severity: $0.severity, text: trimmingLastNewline($0.text)) }
}

private func trimmingLastNewline(_ text: String) -> String {
    text.hasSuffix("\n") ? String(text.dropLast()) : text
}
