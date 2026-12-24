import SwiftUI

@main
struct AnalogDailyApp: App {
    @State private var store = Store()
    @AppStorage("appearance") private var appearance = 0

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .preferredColorScheme(appearance == 1 ? .light : appearance == 2 ? .dark : nil)
                .task { await store.refresh() }
        }
    }
}

struct RootView: View {
    var body: some View {
        TabView {
            Tab("Today", systemImage: "book") { TodayView() }
            Tab("Learn", systemImage: "graduationcap") { LearnView() }
            Tab("Research", systemImage: "doc.text.magnifyingglass") { ResearchView() }
            Tab("Faculty", systemImage: "person.2") { FacultyView() }
            Tab("Follow", systemImage: "antenna.radiowaves.left.and.right") { FollowView() }
        }
        .tabViewStyle(.sidebarAdaptable)
        .modifier(MinimizingTabBar())
    }
}

/// The system tab bar floats and shrinks while scrolling on the newest OS. Older systems keep the standard bar.
struct MinimizingTabBar: ViewModifier {
    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26, *) {
            content.tabBarMinimizeBehavior(.onScrollDown)
        } else {
            content
        }
        #else
        content
        #endif
    }
}
