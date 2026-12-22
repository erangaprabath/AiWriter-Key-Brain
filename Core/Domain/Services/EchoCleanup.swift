//
//  EchoCleanup.swift
//  AiWriter — Core
//
//  Models sometimes answer a translation the way the prompt's examples are
//  written: "heta mn gedara enwa -> Coming home tmrw". This keeps only the
//  part after the arrow, line by line, when the writer's own text had no
//  arrow. Android keeps the same rule in EchoCleanup.kt.
//

import Foundation

enum EchoCleanup {

    private static let arrows = ["->", "→", "=>", "⇒", "⟶", "➡"]

    static func strippingEcho(_ result: String, original: String) -> String {
        guard !arrows.contains(where: original.contains) else { return result }
        let lines = result.components(separatedBy: "\n").map(cleanLine)
        return lines.joined(separator: "\n")
    }

    private static func cleanLine(_ line: String) -> String {
        var cut: String.Index?
        for arrow in arrows {
            if let range = line.range(of: arrow, options: .backwards), range.upperBound > (cut ?? line.startIndex) {
                cut = range.upperBound
            }
        }
        guard let cut else { return line }
        let after = line[cut...].trimmingCharacters(in: .whitespaces)
        guard !after.isEmpty else { return line }
        return unquoted(after)
    }

    private static func unquoted(_ text: String) -> String {
        let quotes: Set<Character> = ["\"", "“", "”", "'", "‘", "’"]
        guard text.count >= 2, let first = text.first, let last = text.last,
              quotes.contains(first), quotes.contains(last) else { return text }
        return String(text.dropFirst().dropLast())
    }
}
