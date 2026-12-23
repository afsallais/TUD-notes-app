import Foundation
import SwiftUI

struct ResearchGroup: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let short: String
    let site: String
    let about: String
}

struct Person: Codable, Identifiable, Hashable {
    let id: Int
    let group: String
    let name: String
    let role: String
    let focus: String
    let ic: Bool
    let profile: String
    let publications: String
    let personal: String?
}

struct FacultyFeed: Codable {
    var source: String?
    var groups: [ResearchGroup]
    var faculty: [Person]
    static let empty = FacultyFeed(source: nil, groups: [], faculty: [])
}

struct PaperLinks: Codable, Hashable {
    let repository: String?
    let fullText: String?
    let doi: String?
    let other: String?
}

struct Paper: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let venue: String
    let who: [Int]
    let tags: [String]
    let links: PaperLinks

    var primaryLink: URL? {
        [links.repository, links.fullText, links.doi, links.other]
            .compactMap { $0 }
            .compactMap(URL.init(string:))
            .first
    }
}

struct PapersFeed: Codable {
    var papers: [Paper]
    static let empty = PapersFeed(papers: [])
}

struct FollowCategory: Codable, Identifiable, Hashable {
    let id: String
    let name: String
}

struct FollowItem: Codable, Identifiable, Hashable {
    let id: String
    let cat: String
    let title: String
    let why: String
    let url: String
    let latest: String
}

struct FollowFeed: Codable {
    var asOf: String
    var categories: [FollowCategory]
    var items: [FollowItem]
    static let empty = FollowFeed(asOf: "", categories: [], items: [])
}

struct Highlight: Codable, Hashable {
    let label: String
    let color: String
    let text: String
}

struct Reference: Codable, Hashable {
    let title: String
    let url: String
}

struct LessonBlock: Codable, Hashable {
    let kind: String
    let text: String
}

struct SelfCheck: Codable, Hashable {
    let q: String
    let a: String
}

struct Lesson: Codable, Identifiable, Hashable {
    let id: String
    let number: Int
    let date: String
    let title: String
    let highlights: [Highlight]
    let reference: Reference?
    let blocks: [LessonBlock]
    let check: SelfCheck?
}

struct ReviewCard: Codable, Hashable {
    let source: String
    let q: String
    let a: String
}

struct FormulaEntry: Codable, Hashable {
    let source: String
    let t: String
}

struct LessonFeed: Codable {
    var asOf: String
    var lessons: [Lesson]
    var trail: [String]
    var cards: [ReviewCard]
    var formulas: [FormulaEntry]
    static let empty = LessonFeed(asOf: "", lessons: [], trail: [], cards: [], formulas: [])
}

/// Text markup used in the feeds: **bold** and ==colour|highlighted text==.
enum Markup {
    static func attributed(_ source: String) -> AttributedString {
        var out = AttributedString()
        let pattern = #"==(pink|yellow|green|purple)\|(.+?)==|\*\*(.+?)\*\*"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return AttributedString(source) }
        let ns = source as NSString
        var cursor = 0
        for match in regex.matches(in: source, range: NSRange(location: 0, length: ns.length)) {
            if match.range.location > cursor {
                out += AttributedString(ns.substring(with: NSRange(location: cursor, length: match.range.location - cursor)))
            }
            if match.range(at: 1).location != NSNotFound {
                var piece = AttributedString(ns.substring(with: match.range(at: 2)))
                piece.backgroundColor = color(ns.substring(with: match.range(at: 1))).opacity(0.28)
                out += piece
            } else {
                var piece = AttributedString(ns.substring(with: match.range(at: 3)))
                piece.inlinePresentationIntent = .stronglyEmphasized
                out += piece
            }
            cursor = match.range.location + match.range.length
        }
        if cursor < ns.length {
            out += AttributedString(ns.substring(from: cursor))
        }
        return out
    }

    static func color(_ name: String) -> Color {
        switch name {
        case "pink": return .pink
        case "yellow": return .yellow
        case "green": return .green
        case "purple": return .purple
        default: return .gray
        }
    }
}
