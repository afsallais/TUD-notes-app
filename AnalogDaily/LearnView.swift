import SwiftUI

enum LearnSection: String, CaseIterable, Identifiable {
    case lessons = "Lessons"
    case trail = "Trail"
    case formulas = "Formulas"
    case review = "Review"
    var id: String { rawValue }
}

struct LearnView: View {
    @State private var section: LearnSection = .lessons

    var body: some View {
        NavigationStack {
            Group {
                switch section {
                case .lessons: LessonList()
                case .trail: TrailList()
                case .formulas: FormulaList()
                case .review: ReviewView()
                }
            }
            .navigationTitle("Learn")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .top, spacing: 0) {
                Picker("Section", selection: $section) {
                    ForEach(LearnSection.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.bar)
            }
        }
    }
}

struct LessonList: View {
    @Environment(Store.self) private var store
    @State private var query = ""
    @State private var onlySaved = false

    private var rows: [Lesson] {
        store.lessons.lessons.filter { lesson in
            (!onlySaved || store.isSaved(lesson.id)) &&
            (query.isEmpty || lesson.title.localizedCaseInsensitiveContains(query))
        }
    }

    var body: some View {
        List {
            ForEach(rows) { lesson in
                NavigationLink(value: lesson) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(lesson.date.uppercased()).font(.caption.monospaced()).foregroundStyle(.secondary)
                        Text(lesson.title)
                    }
                    .overlay(alignment: .trailing) {
                        if store.isSaved(lesson.id) {
                            Image(systemName: "bookmark.fill").foregroundStyle(.tint).font(.footnote)
                        }
                    }
                }
            }
            if rows.isEmpty {
                ContentUnavailableView(onlySaved ? "No bookmarks" : "No matches", systemImage: onlySaved ? "bookmark" : "magnifyingglass")
                    .listRowBackground(Color.clear)
            }
        }
        .navigationDestination(for: Lesson.self) { LessonDetail(lesson: $0) }
        .searchable(text: $query, prompt: "Search lessons")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Toggle(isOn: $onlySaved) { Label("Saved only", systemImage: "bookmark") }
            }
        }
    }
}

struct TrailList: View {
    @Environment(Store.self) private var store

    var body: some View {
        List {
            Section {
                ForEach(Array(store.lessons.trail.enumerated()), id: \.offset) { index, title in
                    let done = index < store.lessons.lessons.count
                    HStack(spacing: 12) {
                        Image(systemName: done ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(done ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                        Text("\(index + 1)").font(.footnote.monospaced()).foregroundStyle(.secondary).frame(width: 24, alignment: .trailing)
                        Text(title)
                    }
                }
            } footer: {
                Text("Each topic exists because the one before it had a drawback.")
            }
        }
    }
}

struct FormulaList: View {
    @Environment(Store.self) private var store

    var body: some View {
        List(store.lessons.formulas, id: \.self) { formula in
            VStack(alignment: .leading, spacing: 4) {
                Text(formula.source).font(.caption).foregroundStyle(.secondary)
                Text(formula.t).font(.system(.callout, design: .monospaced))
            }
            .padding(.vertical, 2)
        }
    }
}

struct ReviewView: View {
    @Environment(Store.self) private var store
    @State private var revealed = false

    var body: some View {
        let due = store.dueCards
        Group {
            if let index = due.first {
                let card = store.lessons.cards[index]
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Card \(store.lessons.cards.count - due.count + 1) of \(store.lessons.cards.count) · \(card.source)")
                            .font(.footnote.monospaced())
                            .foregroundStyle(.secondary)
                        Text(card.q).font(.title3.weight(.medium))
                        if revealed {
                            Text(card.a)
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.green.opacity(0.18), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            HStack(spacing: 10) {
                                rateButton("Again", "1 day", days: 1, index: index, role: .destructive)
                                rateButton("Good", "3 days", days: 3, index: index, role: nil)
                                rateButton("Easy", "7 days", days: 7, index: index, role: nil)
                            }
                        } else {
                            Button("Show answer") { withAnimation { revealed = true } }
                                .buttonStyle(.borderedProminent)
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: 640, alignment: .leading)
                    .frame(maxWidth: .infinity)
                }
            } else {
                ContentUnavailableView("All caught up", systemImage: "checkmark.circle", description: Text("Rated cards come back on the date you chose."))
            }
        }
    }

    private func rateButton(_ title: String, _ detail: String, days: Int, index: Int, role: ButtonRole?) -> some View {
        Button(role: role) {
            revealed = false
            store.rate(card: index, days: days)
        } label: {
            VStack(spacing: 2) {
                Text(title).fontWeight(.semibold)
                Text(detail).font(.caption)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
    }
}
