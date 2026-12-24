import SwiftUI

struct LessonContent: View {
    let lesson: Lesson
    @Environment(Store.self) private var store
    @State private var showAnswer = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Lesson \(lesson.number) · \(lesson.date)")
                    .font(.footnote.monospaced())
                    .foregroundStyle(.secondary)
                Text(lesson.title)
                    .font(.largeTitle.bold())
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !lesson.highlights.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Highlights").font(.headline).foregroundStyle(.tint)
                    ForEach(lesson.highlights, id: \.label) { item in
                        Text(highlightText(item))
                            .font(.callout)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            if let ref = lesson.reference, let url = URL(string: ref.url) {
                Link(destination: url) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Circuit reference").font(.subheadline.weight(.semibold))
                            Text(ref.title).font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "arrow.up.right").font(.footnote.weight(.semibold))
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            if lesson.blocks.isEmpty {
                Text("The full text of this lesson arrives with the next daily sync.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(lesson.blocks.enumerated()), id: \.offset) { _, block in
                    if block.kind == "eq" {
                        ScrollView(.horizontal, showsIndicators: false) {
                            Text(block.text)
                                .font(.system(.callout, design: .monospaced))
                                .padding(12)
                        }
                        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    } else {
                        Text(Markup.attributed(block.text))
                            .font(.body)
                            .lineSpacing(3)
                    }
                }
            }

            if let check = lesson.check {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Self-check").font(.headline)
                    Text(check.q).font(.callout)
                    Button(showAnswer ? "Hide answer" : "Show answer") {
                        withAnimation { showAnswer.toggle() }
                    }
                    .buttonStyle(.bordered)
                    if showAnswer {
                        Text(check.a)
                            .font(.system(.callout, design: .monospaced))
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }

    private func highlightText(_ item: Highlight) -> AttributedString {
        var label = AttributedString(item.label + ": ")
        label.inlinePresentationIntent = .stronglyEmphasized
        label.foregroundColor = Markup.color(item.color)
        var body = AttributedString(item.text)
        body.backgroundColor = Markup.color(item.color).opacity(0.25)
        return label + body
    }
}

struct NotesField: View {
    let lessonID: String
    @Environment(Store.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("My notes").font(.headline)
            TextEditor(text: Binding(
                get: { store.note(for: lessonID) },
                set: { store.setNote($0, for: lessonID) }
            ))
            .frame(minHeight: 110)
            .scrollContentBackground(.hidden)
            .padding(8)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}

struct LessonDetail: View {
    let lesson: Lesson
    @Environment(Store.self) private var store

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                LessonContent(lesson: lesson)
                NotesField(lessonID: lesson.id)
            }
            .padding(20)
            .frame(maxWidth: 720, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    store.toggleSaved(lesson.id)
                } label: {
                    Image(systemName: store.isSaved(lesson.id) ? "bookmark.fill" : "bookmark")
                }
                .accessibilityLabel(store.isSaved(lesson.id) ? "Remove bookmark" : "Bookmark lesson")
            }
        }
    }
}

struct TodayView: View {
    @Environment(Store.self) private var store
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            Group {
                if let lesson = store.lessons.lessons.first {
                    ScrollView {
                        if sizeClass == .regular {
                            HStack(alignment: .top, spacing: 28) {
                                VStack(alignment: .leading, spacing: 24) {
                                    LessonContent(lesson: lesson)
                                }
                                .frame(maxWidth: 720, alignment: .leading)
                                sidePanel(for: lesson)
                                    .frame(width: 300)
                            }
                            .padding(24)
                        } else {
                            VStack(alignment: .leading, spacing: 24) {
                                LessonContent(lesson: lesson)
                                NotesField(lessonID: lesson.id)
                            }
                            .padding(20)
                        }
                    }
                    .background(Color(.systemGroupedBackground))
                    .toolbar {
                        ToolbarItem(placement: .primaryAction) {
                            Button {
                                store.toggleSaved(lesson.id)
                            } label: {
                                Image(systemName: store.isSaved(lesson.id) ? "bookmark.fill" : "bookmark")
                            }
                            .accessibilityLabel(store.isSaved(lesson.id) ? "Remove bookmark" : "Bookmark lesson")
                        }
                    }
                } else {
                    ContentUnavailableView("No lesson yet", systemImage: "book", description: Text("Pull down to sync."))
                }
            }
            .navigationTitle("Today")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Settings")
                }
            }
            .refreshable { await store.refresh() }
            .sheet(isPresented: $showSettings) { SettingsView() }
        }
    }

    @ViewBuilder
    private func sidePanel(for lesson: Lesson) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            NotesField(lessonID: lesson.id)

            VStack(alignment: .leading, spacing: 8) {
                Text("Next in the trail").font(.headline)
                ForEach(Array(store.lessons.trail.dropFirst(lesson.number).prefix(3).enumerated()), id: \.offset) { index, title in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("\(lesson.number + index + 1)")
                            .font(.footnote.monospaced())
                            .foregroundStyle(.secondary)
                        Text(title).font(.callout)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Review").font(.headline)
                Text(store.dueCards.isEmpty ? "Nothing due." : "\(store.dueCards.count) of \(store.lessons.cards.count) cards due.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
