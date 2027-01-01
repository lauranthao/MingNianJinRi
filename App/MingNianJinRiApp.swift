import SwiftUI

@main
struct MingNianJinRiApp: App {
    @StateObject private var favorites = FavoritesStore()
    @StateObject private var singerStore = SingerStore()
    @StateObject private var player = PreviewPlayer()
    @StateObject private var updater = UpdateChecker()
    @StateObject private var specialDays = SpecialDaysStore()
    @AppStorage("appearanceMode") private var appearanceMode = AppearanceMode.system.rawValue
    @Environment(\.openURL) private var openURL
    var body: some Scene {
        WindowGroup {
            TabView {
                HomeView()
                    .tabItem { Label("日历", systemImage: "calendar") }
                AlbumsView()
                    .tabItem { Label("画册", systemImage: "square.grid.2x2") }
                FavoritesView()
                    .tabItem { Label("收藏", systemImage: "heart") }
                SettingsView()
                    .tabItem { Label("设置", systemImage: "gearshape") }
            }
            .tint(Color(red: 0.94, green: 0.45, blue: 0.12))
            // 注意顺序：overlay 内容不是 TabView 的子孙，写在 overlay 之前的
            // environmentObject 传不进 overlay，MiniPlayerBar 取不到 player
            // 会在启动时直接崩（build4/build5 进不去的根子）。注入必须在
            // overlay 之后（最外层），overlay 内再显式注入一份双保险。
            .overlay(alignment: .bottom) {
                MiniPlayerBar()
                    .environmentObject(player)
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
            .alert(item: $updater.available) { update in
                Alert(
                    title: Text("发现新版本 \(update.tag)"),
                    message: Text(update.notes.isEmpty ? "有新版本可以更新。" : update.notes),
                    primaryButton: .default(Text("去下载")) { openURL(update.downloadURL) },
                    secondaryButton: .cancel(Text("稍后")) { updater.skipCurrent() }
                )
            }
            .preferredColorScheme(AppearanceMode(rawValue: appearanceMode)?.colorScheme)
            .task { await updater.checkOnLaunch() }
            .environmentObject(favorites)
            .environmentObject(singerStore)
            .environmentObject(player)
            .environmentObject(updater)
            .environmentObject(specialDays)
        }
    }
}
