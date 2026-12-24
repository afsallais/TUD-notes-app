import Foundation
import Observation
import UserNotifications

struct UserState: Codable {
    var saved: Set<String> = []
    var read: Set<String> = []
    var notes: [String: String] = [:]
    var ideas: [String] = []
    var nextDue: [String: Date] = [:]
}

@Observable
final class Store {
    var lessons: LessonFeed = .empty
    var faculty: FacultyFeed = .empty
    var papers: PapersFeed = .empty
    var follow: FollowFeed = .empty
    var state = UserState()
    var syncing = false
    var lastSync: Date?
    var syncFailed = false

    /// Raw files of the feed branch. The bundled copies are used until a download succeeds.
    static let feedBase = URL(string: "https://raw.githubusercontent.com/afsallais/TUD-notes-app/main/data/")!
    private let defaultsKey = "userState.v1"

    init() {
        lessons = Self.bundled("lessons") ?? .empty
        faculty = Self.bundled("faculty") ?? .empty
        papers = Self.bundled("papers") ?? .empty
        follow = Self.bundled("follow") ?? .empty
        if let data = UserDefaults.standard.data(forKey: defaultsKey),
           let saved = try? JSONDecoder().decode(UserState.self, from: data) {
            state = saved
        }
    }

    private static func bundled<T: Decodable>(_ name: String) -> T? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: defaultsKey)
        }
    }

    // MARK: Lookups

    func person(_ id: Int) -> Person? { faculty.faculty.first { $0.id == id } }

    func names(_ ids: [Int]) -> String {
        ids.compactMap { person($0)?.name }.joined(separator: ", ")
    }

    func group(_ id: String) -> ResearchGroup? { faculty.groups.first { $0.id == id } }

    func papers(by personID: Int) -> [Paper] { papers.papers.filter { $0.who.contains(personID) } }

    // MARK: Saved, read, notes

    func isSaved(_ id: String) -> Bool { state.saved.contains(id) }
    func isRead(_ id: String) -> Bool { state.read.contains(id) }

    func toggleSaved(_ id: String) {
        if state.saved.contains(id) { state.saved.remove(id) } else { state.saved.insert(id) }
        persist()
    }

    func toggleRead(_ id: String) {
        if state.read.contains(id) { state.read.remove(id) } else { state.read.insert(id) }
        persist()
    }

    func note(for id: String) -> String { state.notes[id] ?? "" }

    func setNote(_ text: String, for id: String) {
        state.notes[id] = text
        persist()
    }

    func addIdea(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        state.ideas.insert(trimmed, at: 0)
        persist()
    }

    func deleteIdeas(at offsets: IndexSet) {
        state.ideas.remove(atOffsets: offsets)
        persist()
    }

    // MARK: Review

    func isDue(_ index: Int) -> Bool {
        (state.nextDue["card\(index)"] ?? .distantPast) <= Date()
    }

    var dueCards: [Int] {
        lessons.cards.indices.filter(isDue)
    }

    func rate(card index: Int, days: Int) {
        state.nextDue["card\(index)"] = Calendar.current.date(byAdding: .day, value: days, to: Date())
        persist()
    }

    // MARK: Feeds

    func refresh() async {
        guard !syncing else { return }
        syncing = true
        defer { syncing = false }
        async let l: LessonFeed? = Self.download("lessons")
        async let f: FacultyFeed? = Self.download("faculty")
        async let p: PapersFeed? = Self.download("papers")
        async let w: FollowFeed? = Self.download("follow")
        let (newL, newF, newP, newW) = await (l, f, p, w)
        if let newL { lessons = newL }
        if let newF { faculty = newF }
        if let newP { papers = newP }
        if let newW { follow = newW }
        let any = newL != nil || newF != nil || newP != nil || newW != nil
        if any { lastSync = Date() }
        syncFailed = !any
    }

    private static func download<T: Decodable>(_ name: String) async -> T? {
        let url = feedBase.appendingPathComponent("\(name).json")
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 15
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    // MARK: Reminder

    func setReminder(enabled: Bool) async -> Bool {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["daily-lesson"])
        guard enabled else { return true }
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return false }
        let content = UNMutableNotificationContent()
        content.title = "Today's analog lesson"
        content.body = "A new lesson is ready."
        var when = DateComponents()
        when.hour = 7
        when.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: true)
        try? await center.add(UNNotificationRequest(identifier: "daily-lesson", content: content, trigger: trigger))
        return true
    }
}
