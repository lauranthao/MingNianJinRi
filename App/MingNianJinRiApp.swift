import SwiftUI

@main
struct MingNianJinRiApp: App {
    @StateObject private var favorites = FavoritesStore()
    @StateObject private var singerStore = SingerStore()
    var body: some Scene {
        WindowGroup {
            TabView {
                HomeView()
                    .tabItem { Label("日历", systemImage: "calendar") }
                AlbumsView()
                    .tabItem { Label("画册", systemImage: "square.grid.2x2") }
                FavoritesView()
                    .tabItem { Label("收藏", systemImage: "heart") }
            }
            .tint(Color(red: 0.94, green: 0.45, blue: 0.12))
            .environmentObject(favorites)
            .environmentObject(singerStore)
        }
    }
}
