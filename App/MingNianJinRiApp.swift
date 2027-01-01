import SwiftUI

@main
struct MingNianJinRiApp: App {
    @StateObject private var favorites = FavoritesStore()
    @StateObject private var singerStore = SingerStore()
    @StateObject private var player = PreviewPlayer()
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
            .environmentObject(player)
            .overlay(alignment: .bottom) {
                MiniPlayerBar()
                    .padding(.bottom, 54)
                    .animation(.spring(response: 0.45, dampingFraction: 0.85), value: player.currentSongID)
            }
            .alert("试听", isPresented: Binding(
                get: { player.notice != nil },
                set: { if !$0 { player.notice = nil } }
            )) {
                Button("知道了", role: .cancel) { player.notice = nil }
            } message: {
                Text(player.notice ?? "")
            }
        }
    }
}
