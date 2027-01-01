import SwiftUI

// MARK: - 外观（深色模式）

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// MARK: - 生日 / 纪念日专属歌词

struct SpecialDay: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var kind: String          // "生日" 或 "纪念日"
    var month: Int
    var day: Int

    var dateText: String { "\(month)月\(day)日" }
    func matches(month: Int, day: Int) -> Bool { self.month == month && self.day == day }
}

final class SpecialDaysStore: ObservableObject {
    @Published var days: [SpecialDay] {
        didSet { save() }
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: "specialDays"),
           let decoded = try? JSONDecoder().decode([SpecialDay].self, from: data) {
            days = decoded
        } else {
            days = []
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(days) {
            UserDefaults.standard.set(data, forKey: "specialDays")
        }
    }

    func add(name: String, kind: String, month: Int, day: Int) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        days.append(SpecialDay(name: trimmed, kind: kind, month: month, day: day))
        days.sort { ($0.month, $0.day) < ($1.month, $1.day) }
    }

    func remove(_ special: SpecialDay) {
        days.removeAll { $0.id == special.id }
    }

    func matching(month: Int, day: Int) -> [SpecialDay] {
        days.filter { $0.matches(month: month, day: day) }
    }

    /// 专属歌词：生日优先挑带「生日」标签的歌，纪念日挑「时间 / 回忆 / 朋友」；
    /// 同一天同一歌手稳定不变，换歌手换一首。
    static func lyric(for special: SpecialDay, info: DayInfo, singer: Singer) -> (song: Song, segment: String) {
        let songs = SongData.songs(for: singer)
        let wantedTags = special.kind == "生日" ? ["生日"] : ["时间", "回忆", "朋友"]
        let pool = songs.filter { song in wantedTags.contains { song.tags.contains($0) } }
        let candidates = pool.isEmpty ? songs : pool
        let singerOffset = (Singer.allCases.firstIndex(of: singer) ?? 0) * 104729
        let seed = info.year * 372 + info.month * 31 + info.day + singerOffset
            + special.name.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        let song = candidates[abs(seed) % candidates.count]
        return (song, LyricPicker.segment(of: song, info: info))
    }
}

/// 首页 / 日期详情的专属日横幅：今天（或这一天）是某人的生日 / 纪念日时出现
struct SpecialDayBanner: View {
    let special: SpecialDay
    let info: DayInfo
    let singer: Singer
    @EnvironmentObject var player: PreviewPlayer

    var body: some View {
        let pick = SpecialDaysStore.lyric(for: special, info: info, singer: singer)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: special.kind == "生日" ? "gift.fill" : "heart.fill")
                    .foregroundStyle(.white)
                Text(special.kind == "生日"
                     ? "今天是\(special.name)的生日"
                     : "今天是\(special.name)纪念日")
                    .font(.system(size: 17, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                TapeSticker(text: "专属歌词", rotation: 2)
            }
            Text("「\(pick.segment)」")
                .font(.system(size: 24, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.leading)
            HStack(spacing: 12) {
                PlayButton(song: pick.song, size: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text("《\(pick.song.title)》· \(singer.name)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                    Text("为这一天挑的歌")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
                AppleMusicButton(song: pick.song, compact: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.orange)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .shadow(color: Theme.orange.opacity(0.35), radius: 10, y: 4)
    }
}

// MARK: - Apple Music 听完整版

/// 跳转 Apple Music 听完整版：先按歌手 + 歌名严格匹配找曲目直达链接，
/// 找不到就打开 Apple Music 搜索页（美区），不拿别的歌冒充。
struct AppleMusicButton: View {
    @EnvironmentObject var player: PreviewPlayer
    @Environment(\.openURL) private var openURL
    let song: Song
    var compact = false
    @State private var opening = false

    var body: some View {
        Button {
            guard !opening else { return }
            opening = true
            Task {
                let url = await player.appleMusicURL(for: song)
                opening = false
                openURL(url)
            }
        } label: {
            HStack(spacing: 7) {
                if opening {
                    ProgressView().tint(compact ? .white : Theme.orange).scaleEffect(0.8)
                } else {
                    Image(systemName: "music.note")
                        .font(.system(size: compact ? 13 : 15, weight: .black))
                }
                Text(opening ? "打开中…" : "Apple Music 听完整版")
                    .font(.system(size: compact ? 13 : 15, weight: .bold))
            }
            .foregroundStyle(compact ? .white : Theme.orange)
            .padding(.horizontal, compact ? 12 : 16)
            .padding(.vertical, compact ? 8 : 10)
            .background(compact ? Color.white.opacity(0.22) : Theme.card)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(compact ? Color.white.opacity(0.5) : Theme.orange.opacity(0.55), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(opening)
        .accessibilityLabel("在 Apple Music 听《\(song.title)》完整版")
    }
}
