import SwiftUI

/// iPad / iPhone duo 大屏适配：
/// - 宽度 >= 700（iPad 竖横屏、duo 展开）：左侧边栏 + 右内容区
/// - 宽度 < 700（手机、duo 合上、iPad 分屏窄窗）：原来的底部 TabView
/// 各页面内部再按自己的容器宽度决定单栏居中还是双栏，
/// 所以分屏拖动、折叠展开、横竖屏旋转都会自动切换布局。
enum AppSection: String, CaseIterable, Identifiable, Hashable {
    case calendar, albums, special, favorites, settings
    var id: String { rawValue }
    var title: String {
        switch self {
        case .calendar: return "日历"
        case .albums: return "画册"
        case .special: return "纪念日"
        case .favorites: return "收藏"
        case .settings: return "设置"
        }
    }
    var icon: String {
        switch self {
        case .calendar: return "calendar"
        case .albums: return "square.grid.2x2"
        case .special: return "heart"
        case .favorites: return "star"
        case .settings: return "gearshape"
        }
    }
}

struct RootView: View {
    @EnvironmentObject var player: PreviewPlayer
    @State private var selection: AppSection = .calendar

    var body: some View {
        GeometryReader { geo in
            let isWide = geo.size.width >= 700
            Group {
                if isWide {
                    NavigationSplitView {
                        sidebar
                            .navigationSplitViewColumnWidth(min: 210, ideal: 240, max: 280)
                    } detail: {
                        detail
                    }
                } else {
                    TabView(selection: $selection) {
                        HomeView()
                            .tabItem { Label(AppSection.calendar.title, systemImage: AppSection.calendar.icon) }
                            .tag(AppSection.calendar)
                        AlbumsView()
                            .tabItem { Label(AppSection.albums.title, systemImage: AppSection.albums.icon) }
                            .tag(AppSection.albums)
                        SpecialDaysView()
                            .tabItem { Label(AppSection.special.title, systemImage: AppSection.special.icon) }
                            .tag(AppSection.special)
                        FavoritesView()
                            .tabItem { Label(AppSection.favorites.title, systemImage: AppSection.favorites.icon) }
                            .tag(AppSection.favorites)
                        SettingsView()
                            .tabItem { Label(AppSection.settings.title, systemImage: AppSection.settings.icon) }
                            .tag(AppSection.settings)
                    }
                }
            }
            .onOpenURL { url in
                // 小组件点按：每日歌词回日历，纪念日去纪念日页
                switch url.host {
                case "special": selection = .special
                default: selection = .calendar
                }
            }
            .overlay(alignment: .bottom) {
                MiniPlayerBar()
                    .environmentObject(player)
                    .frame(maxWidth: 620)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, isWide ? 18 : 54)
                    .animation(.spring(response: 0.45, dampingFraction: 0.85), value: player.currentSongID)
            }
        }
    }

    /// 大屏五页常驻，切换侧边栏不丢月历位置、画册搜索与滚动状态
    private var detail: some View {
        ZStack {
            page(.calendar) { HomeView() }
            page(.albums) { AlbumsView() }
            page(.special) { SpecialDaysView() }
            page(.favorites) { FavoritesView() }
            page(.settings) { SettingsView() }
        }
    }

    private func page<Content: View>(_ section: AppSection,
                                     @ViewBuilder content: () -> Content) -> some View {
        content()
            .opacity(selection == section ? 1 : 0)
            .allowsHitTesting(selection == section)
            .accessibilityHidden(selection != section)
            .zIndex(selection == section ? 1 : 0)
    }

    private var sidebar: some View {
        ZStack {
            PaperBackground()
            VStack(alignment: .leading, spacing: 6) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("明年今日")
                        .font(.system(size: 30, weight: .black, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Text("每天一句歌词")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Theme.muted)
                }
                .padding(.horizontal, 14)
                .padding(.top, 18)
                .padding(.bottom, 16)

                ForEach(AppSection.allCases) { section in
                    Button {
                        selection = section
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: section.icon)
                                .font(.system(size: 18, weight: .bold))
                                .frame(width: 26)
                            Text(section.title)
                                .font(.system(size: 17, weight: .black, design: .rounded))
                            Spacer()
                        }
                        .foregroundStyle(selection == section ? .white : Theme.ink)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(selection == section ? Theme.orange : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(section.title)
                    .accessibilityAddTraits(selection == section ? [.isSelected] : [])
                }

                Spacer()
                Text("明年今日，又再要记起。")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 18)
            }
            .padding(.horizontal, 12)
        }
        .navigationBarHidden(true)
    }
}
