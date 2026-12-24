import SwiftUI

struct ResearchView: View {
    @Environment(Store.self) private var store
    @State private var selection: String?
    @State private var tag = "All"
    @State private var readingList = false

    private var tags: [String] {
        let all = Set(store.papers.papers.flatMap(\.tags))
        return ["All"] + all.sorted()
    }

    private var rows: [Paper] {
        store.papers.papers.filter { paper in
            (tag == "All" || paper.tags.contains(tag)) && (!readingList || store.isSaved(paper.id))
        }
    }

    var body: some View {
        NavigationSplitView {
            List(rows, selection: $selection) { paper in
                PaperRow(paper: paper)
                    .tag(paper.id)
                    .swipeActions(edge: .trailing) {
                        Button {
                            store.toggleSaved(paper.id)
                        } label: {
                            Label("Reading list", systemImage: "bookmark")
                        }
                        .tint(.accentColor)
                    }
                    .swipeActions(edge: .leading) {
                        Button {
                            store.toggleRead(paper.id)
                        } label: {
                            Label("Read", systemImage: "checkmark")
                        }
                        .tint(.green)
                    }
            }
            .overlay {
                if rows.isEmpty {
                    ContentUnavailableView(readingList ? "Reading list is empty" : "No papers", systemImage: "doc.text")
                }
            }
            .navigationTitle("Research")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Topic", selection: $tag) {
                            ForEach(tags, id: \.self) { Text($0).tag($0) }
                        }
                        Toggle("Reading list only", isOn: $readingList)
                    } label: {
                        Image(systemName: (tag != "All" || readingList) ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                    }
                    .accessibilityLabel("Filter")
                }
            }
        } detail: {
            if let id = selection, let paper = store.papers.papers.first(where: { $0.id == id }) {
                PaperDetail(paper: paper)
            } else {
                ContentUnavailableView("Select a paper", systemImage: "doc.text.magnifyingglass")
            }
        }
    }
}

struct PaperRow: View {
    let paper: Paper
    @Environment(Store.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(paper.venue)
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)
            Text(paper.title)
                .font(.headline)
                .lineLimit(3)
            Text(store.names(Array(paper.who.prefix(2))))
                .font(.subheadline)
                .foregroundStyle(.tint)
            HStack(spacing: 8) {
                Text(paper.tags.joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if store.isRead(paper.id) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).font(.footnote)
                }
                if store.isSaved(paper.id) {
                    Image(systemName: "bookmark.fill").foregroundStyle(.tint).font(.footnote)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct PaperDetail: View {
    let paper: Paper
    @Environment(Store.self) private var store

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(paper.venue.uppercased()).font(.caption.monospaced()).foregroundStyle(.secondary)
                    Text(paper.title).font(.title2.bold())
                    Text(store.names(paper.who)).font(.subheadline).foregroundStyle(.tint)
                    Text(paper.tags.joined(separator: " · ")).font(.footnote).foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section {
                Button {
                    store.toggleSaved(paper.id)
                } label: {
                    Label(store.isSaved(paper.id) ? "In reading list" : "Add to reading list",
                          systemImage: store.isSaved(paper.id) ? "bookmark.fill" : "bookmark")
                }
                Button {
                    store.toggleRead(paper.id)
                } label: {
                    Label(store.isRead(paper.id) ? "Marked as read" : "Mark as read",
                          systemImage: store.isRead(paper.id) ? "checkmark.circle.fill" : "checkmark.circle")
                }
            }

            Section("Open the paper") {
                linkRow("TU Delft repository record", paper.links.repository)
                linkRow("Full text", paper.links.fullText)
                linkRow("Publisher page (DOI)", paper.links.doi)
                linkRow("Department news item", paper.links.other)
            }

            Section("Authors at TU Delft") {
                ForEach(paper.who, id: \.self) { id in
                    if let person = store.person(id) {
                        Link(destination: URL(string: person.profile)!) {
                            Label(person.name, systemImage: "person.crop.circle")
                        }
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func linkRow(_ title: String, _ urlString: String?) -> some View {
        if let urlString, let url = URL(string: urlString) {
            Link(destination: url) {
                HStack {
                    Text(title)
                    Spacer()
                    Image(systemName: "arrow.up.right").font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
    }
}
