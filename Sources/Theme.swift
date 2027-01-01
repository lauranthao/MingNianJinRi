import SwiftUI
import UIKit
import WidgetKit

enum Theme {
    /// 深色模式：跟随系统外观自动切换（设置里也可手动选浅色/深色）。
    /// 浅色是原来的米白纸面，深色是暖炭纸面，橙色点缀不变。
    private static func dynamic(light: (Double, Double, Double),
                                dark: (Double, Double, Double),
                                alpha: Double = 1,
                                darkAlpha: Double? = nil) -> Color {
        Color(uiColor: UIColor { trait in
            let isDark = trait.userInterfaceStyle == .dark
            let c = isDark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2,
                           alpha: isDark ? (darkAlpha ?? alpha) : alpha)
        })
    }
    static let paper = dynamic(light: (0.98, 0.96, 0.91), dark: (0.10, 0.09, 0.08))
    static let ink = dynamic(light: (0.12, 0.11, 0.10), dark: (0.95, 0.92, 0.86))
    /// 压在 ink 色按钮上的字：浅色白字，深色墨字
    static let onInk = dynamic(light: (1, 1, 1), dark: (0.12, 0.11, 0.10))
    static let orange = Color(red: 0.94, green: 0.45, blue: 0.12)
    static let muted = dynamic(light: (0.45, 0.42, 0.38), dark: (0.68, 0.64, 0.58))
    static let card = dynamic(light: (1, 1, 1), dark: (1, 1, 1), alpha: 0.65, darkAlpha: 0.08)
    static let cardSoft = dynamic(light: (1, 1, 1), dark: (1, 1, 1), alpha: 0.45, darkAlpha: 0.05)
    static let line = dynamic(light: (0.12, 0.11, 0.10), dark: (0.95, 0.92, 0.86), alpha: 0.18)
    /// 封面永远是米白纸面（墨线肖像在深色底上看不清），不随深色模式变
    static let coverPaper = Color(red: 0.98, green: 0.96, blue: 0.91)
    static let coverInk = Color(red: 0.12, green: 0.11, blue: 0.10)
    static let coverMuted = Color(red: 0.45, green: 0.42, blue: 0.38)
}

struct PaperBackground: View {
    var body: some View {
        ZStack {
            Theme.paper.ignoresSafeArea()
            // 手账横线
            GeometryReader { geo in
                Path { p in
                    var y: CGFloat = 90
                    while y < geo.size.height {
                        p.move(to: CGPoint(x: 0, y: y))
                        p.addLine(to: CGPoint(x: geo.size.width, y: y))
                        y += 34
                    }
                }
                .stroke(Theme.line.opacity(0.35), style: StrokeStyle(lineWidth: 0.6, dash: [2, 5]))
            }
            .ignoresSafeArea()
        }
    }
}

struct TapeSticker: View {
    var text: String
    var rotation: Double = -3
    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(Theme.orange.opacity(0.9))
            .rotationEffect(.degrees(rotation))
            .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
    }
}

final class FavoritesStore: ObservableObject {
    @Published var ids: Set<String> {
        didSet { UserDefaults.standard.set(Array(ids), forKey: "favoriteSongIDs") }
    }
    init() {
        ids = Set(UserDefaults.standard.stringArray(forKey: "favoriteSongIDs") ?? [])
    }
    func toggle(_ id: String) {
        if ids.contains(id) { ids.remove(id) } else { ids.insert(id) }
    }
    func contains(_ id: String) -> Bool { ids.contains(id) }
}

struct HeartButton: View {
    @EnvironmentObject var favorites: FavoritesStore
    let songID: String
    var size: CGFloat = 20
    var body: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.55)) { favorites.toggle(songID) }
        } label: {
            Image(systemName: favorites.contains(songID) ? "heart.fill" : "heart")
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(favorites.contains(songID) ? Theme.orange : Theme.muted)
                .scaleEffect(favorites.contains(songID) ? 1.12 : 1.0)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(favorites.contains(songID) ? "取消收藏" : "收藏")
    }
}

final class SingerStore: ObservableObject {
    @Published var singer: Singer {
        didSet {
            guard singer != oldValue else { return }
            // 写进 App Group 共享容器并刷新小组件，
            // 桌面 / 锁屏小组件立刻跟随新歌手
            SharedSingerSelection.save(singer)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    init() {
        singer = SharedSingerSelection.load()
        // 同步一份到共享容器（旧版本只存了本机时靠这步迁移），
        // 并刷新小组件，让它跟上当前歌手
        SharedSingerSelection.save(singer)
        WidgetCenter.shared.reloadAllTimelines()
    }
}

/// 顶部歌手切换：横向滚动胶囊，十位歌手
struct SingerSwitcher: View {
    @EnvironmentObject var singerStore: SingerStore
    var body: some View {
        // 大屏一排全放下就直接排，窄屏横向滚动
        ViewThatFits(in: .horizontal) {
            singerRow
            ScrollView(.horizontal, showsIndicators: false) {
                singerRow
            }
        }
    }

    private var singerRow: some View {
            HStack(spacing: 8) {
                ForEach(Singer.allCases) { singer in
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            singerStore.singer = singer
                        }
                    } label: {
                        Text(singer.name)
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundStyle(singerStore.singer == singer ? .white : Theme.ink)
                            .padding(.horizontal, 15)
                            .padding(.vertical, 8)
                            .background(singerStore.singer == singer ? Theme.orange : Theme.card)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(singerStore.singer == singer ? Theme.orange : Theme.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("切换到\(singer.name)")
                }
            }
            .padding(.vertical, 2)
    }
}
