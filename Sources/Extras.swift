import SwiftUI
import UIKit
import WidgetKit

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
    var year: Int?            // 出生年 / 纪念日起始年，可不填；旧数据无此字段也能读

    var isBirthday: Bool { kind == "生日" }
    var icon: String { isBirthday ? "gift.fill" : "heart.fill" }
    var title: String { isBirthday ? "\(name)的生日" : "\(name)纪念日" }
    var dateText: String { "\(month)月\(day)日" }
    func matches(month: Int, day: Int) -> Bool { self.month == month && self.day == day }

    /// 下一次到来的日期与剩余天数（今天为 0）
    var next: (date: Date, daysLeft: Int) {
        SpecialDayCore.nextOccurrence(month: month, day: day, from: Date())
    }
    var daysLeft: Int { next.daysLeft }
    var countdownText: String {
        switch daysLeft {
        case 0: return "就是今天"
        case 1: return "就是明天"
        default: return "还有 \(daysLeft) 天"
        }
    }
    /// 下一次到来时是第几年 / 几岁（填了年份才有）
    var ordinalText: String? {
        guard let year else { return nil }
        let targetYear = CalendarEngine.gregorian.component(.year, from: next.date)
        let n = targetYear - year
        guard n > 0 else { return nil }
        return isBirthday ? "\(n) 岁生日" : "第 \(n) 年"
    }
    /// 纪念日已走过的天数（填了起始年才有，含今天）
    var elapsedDays: Int? {
        guard let year, !isBirthday else { return nil }
        let cal = CalendarEngine.gregorian
        let normalized = SpecialDayCore.normalized(month: month, day: day)
        guard let start = cal.date(from: DateComponents(year: year, month: normalized.month, day: normalized.day)) else { return nil }
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: start), to: cal.startOfDay(for: Date())).day ?? 0
        return days >= 0 ? days + 1 : nil
    }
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
        // 旧版本只存本机：启动时同步一份到共享容器，
        // 小组件不用等下一次增删改就能读到已有纪念日。
        syncToWidget()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(days) {
            UserDefaults.standard.set(data, forKey: "specialDays")
        }
        syncToWidget()
    }

    /// 写共享容器并立刻刷新纪念日小组件（桌面 + 锁屏同 kind）。
    private func syncToWidget() {
        SharedSpecialDays.save(days.map {
            SharedSpecialDays.Record(name: $0.name, kind: $0.kind,
                                    month: $0.month, day: $0.day, year: $0.year)
        })
        WidgetCenter.shared.reloadTimelines(ofKind: "MingNianJinRiSpecialWidget")
    }

    /// 按倒计时从近到远排（今天的排最前）
    var sortedByCountdown: [SpecialDay] {
        days.sorted { ($0.daysLeft, $0.month, $0.day) < ($1.daysLeft, $1.month, $1.day) }
    }

    @discardableResult
    func add(name: String, kind: String, month: Int, day: Int, year: Int? = nil) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        let normalized = SpecialDayCore.normalized(month: month, day: day)
        guard !days.contains(where: {
            $0.name == trimmed && $0.kind == kind && $0.month == normalized.month && $0.day == normalized.day
        }) else { return false }
        days.append(SpecialDay(name: trimmed, kind: kind, month: normalized.month, day: normalized.day, year: year))
        return true
    }

    @discardableResult
    func update(_ special: SpecialDay, name: String, kind: String, month: Int, day: Int, year: Int?) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = days.firstIndex(where: { $0.id == special.id }) else { return false }
        let normalized = SpecialDayCore.normalized(month: month, day: day)
        guard !days.contains(where: {
            $0.id != special.id && $0.name == trimmed && $0.kind == kind
                && $0.month == normalized.month && $0.day == normalized.day
        }) else { return false }
        days[index].name = trimmed
        days[index].kind = kind
        days[index].month = normalized.month
        days[index].day = normalized.day
        days[index].year = year
        return true
    }

    func remove(_ special: SpecialDay) {
        days.removeAll { $0.id == special.id }
    }

    /// 2 月 29 日在平年落在 2 月 28 日，与小组件倒计时一致
    func matching(year: Int, month: Int, day: Int) -> [SpecialDay] {
        let isLeapYear = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
        return days.filter { special in
            if special.matches(month: month, day: day) { return true }
            return !isLeapYear && special.month == 2 && special.day == 29 && month == 2 && day == 28
        }
    }

    /// 专属歌词与小组件共用 Shared 里的同一套挑选逻辑
    static func lyric(for special: SpecialDay, info: DayInfo, singer: Singer) -> (song: Song, segment: String) {
        SpecialDayCore.lyric(name: special.name, kind: special.kind, info: info, singer: singer)
    }
}

/// 首页 / 日期详情的专属日横幅：今天（或这一天）是某人的生日 / 纪念日时出现
struct SpecialDayBanner: View {
    let special: SpecialDay
    let info: DayInfo
    let singer: Singer
    @EnvironmentObject var player: PreviewPlayer

    private var bannerTitle: String {
        let today = CalendarEngine.info(for: Date())
        let isToday = info.year == today.year && info.month == today.month && info.day == today.day
        if special.kind == "生日" {
            return isToday ? "今天是\(special.name)的生日" : "\(info.month)月\(info.day)日是\(special.name)的生日"
        }
        return isToday ? "今天是\(special.name)纪念日" : "\(info.month)月\(info.day)日是\(special.name)纪念日"
    }

    var body: some View {
        let pick = SpecialDaysStore.lyric(for: special, info: info, singer: singer)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: special.kind == "生日" ? "gift.fill" : "heart.fill")
                    .foregroundStyle(.white)
                Text(bannerTitle)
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
                    Text(special.ordinalText.map { "\($0) · 为这一天挑的歌" } ?? "为这一天挑的歌")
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
    let song: Song
    var compact = false
    /// 提前查好的曲目直达链接（带歌曲 ID，换歌后绝不误开上一首）
    @State private var resolved: (songID: String, url: URL)?

    var body: some View {
        Button {
            openAppleMusic()
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "music.note")
                    .font(.system(size: compact ? 13 : 15, weight: .black))
                Text("Apple Music 听完整版")
                    .font(.system(size: compact ? 13 : 15, weight: .bold))
                    .lineLimit(1)
            }
            .foregroundStyle(compact ? .white : Theme.orange)
            .padding(.horizontal, compact ? 12 : 16)
            .padding(.vertical, compact ? 8 : 10)
            .background(compact ? Color.white.opacity(0.22) : Theme.card)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(compact ? Color.white.opacity(0.5) : Theme.orange.opacity(0.55), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("在 Apple Music 听《\(song.title)》完整版")
        .task(id: song.id) {
            resolved = nil
            let url = await player.appleMusicURL(for: song)
            if !Task.isCancelled { resolved = (song.id, url) }
        }
    }

    /// 点按立刻跳：有直达链接用直达，没有就先打开 Apple Music 搜索页，
    /// 绝不等网络查完才跳（旧版查不到 / 网络慢时点了像没反应）。
    /// music:// 直达音乐 App，失败再退 https 通用链接。
    private func openAppleMusic() {
        let target = (resolved?.songID == song.id ? resolved?.url : nil)
            ?? PreviewPlayer.appleMusicSearchURL(for: song)
        UIApplication.shared.open(target, options: [:]) { success in
            guard !success else { return }
            UIApplication.shared.open(PreviewPlayer.appleMusicWebSearchURL(for: song), options: [:], completionHandler: nil)
        }
    }
}
