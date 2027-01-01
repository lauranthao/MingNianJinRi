import SwiftUI

enum Theme {
    static let paper = Color(red: 0.98, green: 0.96, blue: 0.91)
    static let ink = Color(red: 0.12, green: 0.11, blue: 0.10)
    static let orange = Color(red: 0.94, green: 0.45, blue: 0.12)
    static let muted = Color(red: 0.45, green: 0.42, blue: 0.38)
    static let card = Color.white.opacity(0.65)
    static let line = Color(red: 0.12, green: 0.11, blue: 0.10).opacity(0.18)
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
        didSet { UserDefaults.standard.set(singer.rawValue, forKey: "selectedSinger") }
    }
    init() {
        singer = Singer(rawValue: UserDefaults.standard.string(forKey: "selectedSinger") ?? "") ?? .eason
    }
}

/// 顶部歌手切换：横向滚动胶囊，十位歌手
struct SingerSwitcher: View {
    @EnvironmentObject var singerStore: SingerStore
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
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
                            .background(singerStore.singer == singer ? Theme.orange : Color.white.opacity(0.55))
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
}
