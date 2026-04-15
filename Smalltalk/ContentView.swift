import SwiftUI

struct ContentView: View {
    @StateObject private var store = AppStore()

    var body: some View {
        TabView(selection: $store.selectedTab) {
            TodayView(store: store)
                .tabItem {
                    Label("Today", systemImage: "ticket")
                }
                .tag(AppTab.today)

            ScenesView(store: store)
                .tabItem {
                    Label("Scenes", systemImage: "square.grid.2x2")
                }
                .tag(AppTab.scenes)

            PracticeView(store: store)
                .tabItem {
                    Label("Practice", systemImage: "bubble.left.and.text.bubble.right")
                }
                .tag(AppTab.practice)

            TrendingView(store: store)
                .tabItem {
                    Label("Trending", systemImage: "chart.line.uptrend.xyaxis")
                }
                .tag(AppTab.trending)

            SavedView(store: store)
                .tabItem {
                    Label("Saved", systemImage: "bookmark")
                }
                .tag(AppTab.saved)
        }
        .tint(TicketPalette.mintDeep)
        .toolbarBackground(TicketPalette.paper.opacity(0.98), for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}
