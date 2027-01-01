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
            // 大屏（iPad / duo 展开）侧边栏双栏，窄屏底部 Tab，
            // 迷你播放条在 RootView 内。注入在最外层（下方），
            // overlay 是注入的子孙，取得到 player（build4/5 崩溃教训）。
            RootView()
            .tint(Color(red: 0.94, green: 0.45, blue: 0.12))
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
