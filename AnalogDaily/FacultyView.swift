import SwiftUI

struct FacultyView: View {
    @Environment(Store.self) private var store
    @State private var selection: Int?
    @State private var query = ""
    @State private var groupFilter = "all"

    private func people(in group: ResearchGroup) -> [Person] {
        store.faculty.faculty.filter { person in
            guard person.group == group.id else { return false }
            switch groupFilter {
            case "all": break
            case "ic": if !person.ic { return false }
            default: if person.group != groupFilter { return false }
            }
            guard !query.isEmpty else { return true }
            return person.name.localizedCaseInsensitiveContains(query)
                || person.focus.localizedCaseInsensitiveContains(query)
                || person.role.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                ForEach(store.faculty.groups) { group in
                    let members = people(in: group)
                    if !members.isEmpty {
                        Section {
                            ForEach(members) { person in
                                PersonRow(person: person).tag(person.id)
                            }
                        } header: {
                            Text(group.name)
                        }
                    }
                }
            }
            .navigationTitle("Faculty")
            .searchable(text: $query, prompt: "Name or topic")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Show", selection: $groupFilter) {
                            Text("Everyone").tag("all")
                            Text("IC design").tag("ic")
                            ForEach(store.faculty.groups) { Text($0.short).tag($0.id) }
                        }
                    } label: {
                        Image(systemName: groupFilter == "all" ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                    }
                    .accessibilityLabel("Filter")
                }
            }
        } detail: {
            if let id = selection, let person = store.person(id) {
                PersonDetail(person: person)
            } else {
                ContentUnavailableView("Select a person", systemImage: "person.2")
            }
        }
    }
}

struct PersonRow: View {
    let person: Person

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Text(person.name).font(.headline)
                if person.ic {
                    Text("IC")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.tint)
                }
            }
            Text(person.role).font(.caption).foregroundStyle(.secondary)
            if !person.focus.isEmpty {
                Text(person.focus).font(.subheadline).lineLimit(2)
            }
        }
        .padding(.vertical, 2)
    }
}

struct PersonDetail: View {
    let person: Person
    @Environment(Store.self) private var store

    var body: some View {
        let group = store.group(person.group)
        let papers = store.papers(by: person.id)
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(group?.short ?? "").font(.caption.monospaced()).foregroundStyle(.secondary)
                    Text(person.name).font(.largeTitle.bold())
                    Text(person.role).foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            if let group {
                Section("Research group") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(group.name).font(.headline).foregroundStyle(.tint)
                        Text(group.about).font(.subheadline).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }

            Section("Research focus") {
                Text(person.focus.isEmpty ? "Not listed on the department page." : person.focus)
            }

            Section("TU Delft websites") {
                linkRow("Profile page", person.profile)
                linkRow("Publications list", person.publications)
                if let group { linkRow("\(group.short) group website", group.site) }
                if let personal = person.personal { linkRow("Personal website", personal) }
            }

            Section("Papers") {
                if papers.isEmpty {
                    Text("No featured paper yet. Open the publications list to browse all of their papers.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                ForEach(papers) { paper in
                    if let url = paper.primaryLink {
                        Link(destination: url) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(paper.title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                                Text("\(paper.venue) · \(paper.tags.joined(separator: " · "))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func linkRow(_ title: String, _ urlString: String) -> some View {
        if let url = URL(string: urlString) {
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
