//
//  Credits.swift
//  Staccata
//

import Foundation

/// The text of LICENSE-circuits.txt, split into paragraphs with web addresses as links.
nonisolated struct Credits: Sendable {
    /// The first two paragraphs, about the app itself.
    let about: [AttributedString]
    /// Where the circuit outlines come from, with their licenses.
    let sources: [AttributedString]

    init(text: String) {
        let paragraphs = text
            .components(separatedBy: "\n\n")
            .map(Self.unwrapped)
            .filter { !$0.isEmpty }
            .map(Self.linked)
        about = Array(paragraphs.prefix(2))
        sources = Array(paragraphs.dropFirst(2))
    }

    /// The license texts break lines at a fixed width. Joins those lines again, and keeps the short
    /// ones that stand alone, such as titles and addresses.
    private static func unwrapped(_ paragraph: String) -> String {
        let lines = paragraph
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        var result = ""
        var previous = ""
        for line in lines {
            let standsAlone = line.hasPrefix("http") || line.hasPrefix("©") || previous.hasPrefix("http")
            let isWrapped = previous.count >= 55 && !standsAlone
            if !result.isEmpty { result += isWrapped ? " " : "\n" }
            result += line
            previous = line
        }
        return result
    }

    private static func linked(_ text: String) -> AttributedString {
        var result = AttributedString(text)
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else { return result }
        for match in detector.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let url = match.url,
                  let range = Range(match.range, in: text),
                  text[range].hasPrefix("http"),
                  let linkRange = Range(range, in: result) else { continue }
            result[linkRange].link = url
        }
        return result
    }
}
