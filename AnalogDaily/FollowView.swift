import SwiftUI

struct FollowView: View {
    @Environment(Store.self) private var store

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.follow.categories) { category in
                    let items = store.follow.items.filter { $0.cat == category.id }
                    if !items.isEmpty {
                        Section(category.name) {
                            ForEach(items) { item in
                                if let url = URL(string: item.url) {
                                    Link(destination: url) {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(item.title).font(.headline).foregroundStyle(.primary)
                                            Text(item.why).font(.subheadline).foregroundStyle(.secondary)
                                            if !item.latest.isEmpty {
                                                Text(item.latest)
                                                    .font(.subheadline)
                                                    .foregroundStyle(.tint)
                                            }
                                        }
                                        .padding(.vertical, 2)
                                    }
                                }
                            }
                        }
                    }
                }
                Section {
                } footer: {
                    Text(store.follow.asOf.isEmpty ? "" : "Pages checked daily. Last update \(store.follow.asOf).")
                }
            }
            .navigationTitle("Follow")
            .refreshable { await store.refresh() }
        }
    }
}
