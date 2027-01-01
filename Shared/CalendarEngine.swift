import Foundation

struct DayInfo {
    let date: Date
    let year: Int
    let month: Int
    let day: Int
    let weekday: Int // 1 = Sunday
    let lunarMonth: Int
    let lunarDay: Int
    let isLeapMonth: Bool
    let solarTerm: String?
    let festival: String?

    var weekdayName: String {
        ["星期日", "星期一", "星期二", "星期三", "星期四", "星期五", "星期六"][max(0, min(6, weekday - 1))]
    }
    var lunarText: String {
        let months = ["正月", "二月", "三月", "四月", "五月", "六月", "七月", "八月", "九月", "十月", "冬月", "腊月"]
        let m = months[max(0, min(11, lunarMonth - 1))]
        return (isLeapMonth ? "闰" : "") + m + DayInfo.lunarDayName(lunarDay)
    }
    var lunarShort: String {
        if lunarDay == 1 {
            let months = ["正月", "二月", "三月", "四月", "五月", "六月", "七月", "八月", "九月", "十月", "冬月", "腊月"]
            return (isLeapMonth ? "闰" : "") + months[max(0, min(11, lunarMonth - 1))]
        }
        return DayInfo.lunarDayName(lunarDay)
    }
    /// 节气与节日合并显示，避免「冬至 · 冬至」这类重复
    var occasionText: String? {
        switch (solarTerm, festival) {
        case let (term?, fest?):
            return fest.contains(term) ? fest : "\(term) · \(fest)"
        case let (term?, nil): return term
        case let (nil, fest?): return fest
        case (nil, nil): return nil
        }
    }
    static func lunarDayName(_ d: Int) -> String {
        let ones = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
        switch d {
        case 1...10: return "初" + ones[d]
        case 11...19: return "十" + ones[d - 10]
        case 20: return "二十"
        case 21...29: return "廿" + ones[d - 20]
        case 30: return "三十"
        default: return "\(d)"
        }
    }
}

enum CalendarEngine {
    static var gregorian: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = .current
        c.locale = Locale(identifier: "zh_CN")
        return c
    }
    static var chinese: Calendar {
        var c = Calendar(identifier: .chinese)
        c.timeZone = .current
        c.locale = Locale(identifier: "zh_CN")
        return c
    }

    static let termNames = ["小寒", "大寒", "立春", "雨水", "惊蛰", "春分", "清明", "谷雨",
                            "立夏", "小满", "芒种", "夏至", "小暑", "大暑", "立秋", "处暑",
                            "白露", "秋分", "寒露", "霜降", "立冬", "小雪", "大雪", "冬至"]

    // 2020-2040 二十四节气日期（Asia/Shanghai），按太阳黄经计算生成
    static let termTable: [Int: [String]] = [
        2020: ["1-6", "1-20", "2-4", "2-19", "3-5", "3-20", "4-4", "4-19", "5-5", "5-20", "6-5", "6-21", "7-6", "7-22", "8-7", "8-22", "9-7", "9-22", "10-8", "10-23", "11-7", "11-22", "12-7", "12-21"],
        2021: ["1-5", "1-20", "2-3", "2-18", "3-5", "3-20", "4-4", "4-20", "5-5", "5-21", "6-5", "6-21", "7-7", "7-22", "8-7", "8-23", "9-7", "9-23", "10-8", "10-23", "11-7", "11-22", "12-7", "12-21"],
        2022: ["1-5", "1-20", "2-4", "2-19", "3-5", "3-20", "4-5", "4-20", "5-5", "5-21", "6-6", "6-21", "7-7", "7-23", "8-7", "8-23", "9-7", "9-23", "10-8", "10-23", "11-7", "11-22", "12-7", "12-22"],
        2023: ["1-5", "1-20", "2-4", "2-19", "3-6", "3-21", "4-5", "4-20", "5-6", "5-21", "6-6", "6-21", "7-7", "7-23", "8-8", "8-23", "9-8", "9-23", "10-8", "10-24", "11-8", "11-22", "12-7", "12-22"],
        2024: ["1-6", "1-20", "2-4", "2-19", "3-5", "3-20", "4-4", "4-19", "5-5", "5-20", "6-5", "6-21", "7-6", "7-22", "8-7", "8-22", "9-7", "9-22", "10-8", "10-23", "11-7", "11-22", "12-6", "12-21"],
        2025: ["1-5", "1-20", "2-3", "2-18", "3-5", "3-20", "4-4", "4-20", "5-5", "5-21", "6-5", "6-21", "7-7", "7-22", "8-7", "8-23", "9-7", "9-23", "10-8", "10-23", "11-7", "11-22", "12-7", "12-21"],
        2026: ["1-5", "1-20", "2-4", "2-18", "3-5", "3-20", "4-5", "4-20", "5-5", "5-21", "6-5", "6-21", "7-7", "7-23", "8-7", "8-23", "9-7", "9-23", "10-8", "10-23", "11-7", "11-22", "12-7", "12-22"],
        2027: ["1-5", "1-20", "2-4", "2-19", "3-6", "3-21", "4-5", "4-20", "5-6", "5-21", "6-6", "6-21", "7-7", "7-23", "8-8", "8-23", "9-8", "9-23", "10-8", "10-23", "11-7", "11-22", "12-7", "12-22"],
        2028: ["1-6", "1-20", "2-4", "2-19", "3-5", "3-20", "4-4", "4-19", "5-5", "5-20", "6-5", "6-21", "7-6", "7-22", "8-7", "8-22", "9-7", "9-22", "10-8", "10-23", "11-7", "11-22", "12-6", "12-21"],
        2029: ["1-5", "1-20", "2-3", "2-18", "3-5", "3-20", "4-4", "4-20", "5-5", "5-21", "6-5", "6-21", "7-7", "7-22", "8-7", "8-23", "9-7", "9-23", "10-8", "10-23", "11-7", "11-22", "12-7", "12-21"],
        2030: ["1-5", "1-20", "2-4", "2-18", "3-5", "3-20", "4-5", "4-20", "5-5", "5-21", "6-5", "6-21", "7-7", "7-23", "8-7", "8-23", "9-7", "9-23", "10-8", "10-23", "11-7", "11-22", "12-7", "12-22"],
        2031: ["1-5", "1-20", "2-4", "2-19", "3-6", "3-21", "4-5", "4-20", "5-6", "5-21", "6-6", "6-21", "7-7", "7-23", "8-8", "8-23", "9-8", "9-23", "10-8", "10-23", "11-7", "11-22", "12-7", "12-22"],
        2032: ["1-6", "1-20", "2-4", "2-19", "3-5", "3-20", "4-4", "4-19", "5-5", "5-20", "6-5", "6-21", "7-6", "7-22", "8-7", "8-22", "9-7", "9-22", "10-8", "10-23", "11-7", "11-22", "12-6", "12-21"],
        2033: ["1-5", "1-20", "2-3", "2-18", "3-5", "3-20", "4-4", "4-20", "5-5", "5-21", "6-5", "6-21", "7-7", "7-22", "8-7", "8-23", "9-7", "9-23", "10-8", "10-23", "11-7", "11-22", "12-7", "12-21"],
        2034: ["1-5", "1-20", "2-4", "2-18", "3-5", "3-20", "4-5", "4-20", "5-5", "5-21", "6-5", "6-21", "7-7", "7-23", "8-7", "8-23", "9-7", "9-23", "10-8", "10-23", "11-7", "11-22", "12-7", "12-22"],
        2035: ["1-5", "1-20", "2-4", "2-19", "3-6", "3-21", "4-5", "4-20", "5-5", "5-21", "6-6", "6-21", "7-7", "7-23", "8-7", "8-23", "9-8", "9-23", "10-8", "10-23", "11-7", "11-22", "12-7", "12-22"],
        2036: ["1-6", "1-20", "2-4", "2-19", "3-5", "3-20", "4-4", "4-19", "5-5", "5-20", "6-5", "6-21", "7-6", "7-22", "8-7", "8-22", "9-7", "9-22", "10-8", "10-23", "11-7", "11-22", "12-6", "12-21"],
        2037: ["1-5", "1-20", "2-3", "2-18", "3-5", "3-20", "4-4", "4-20", "5-5", "5-21", "6-5", "6-21", "7-7", "7-22", "8-7", "8-23", "9-7", "9-23", "10-8", "10-23", "11-7", "11-22", "12-7", "12-21"],
        2038: ["1-5", "1-20", "2-4", "2-18", "3-5", "3-20", "4-5", "4-20", "5-5", "5-21", "6-5", "6-21", "7-7", "7-23", "8-7", "8-23", "9-7", "9-23", "10-8", "10-23", "11-7", "11-22", "12-7", "12-22"],
        2039: ["1-5", "1-20", "2-4", "2-19", "3-6", "3-21", "4-5", "4-20", "5-5", "5-21", "6-6", "6-21", "7-7", "7-23", "8-7", "8-23", "9-8", "9-23", "10-8", "10-23", "11-7", "11-22", "12-7", "12-22"],
        2040: ["1-6", "1-20", "2-4", "2-19", "3-5", "3-20", "4-4", "4-19", "5-5", "5-20", "6-5", "6-21", "7-6", "7-22", "8-7", "8-22", "9-7", "9-22", "10-8", "10-23", "11-7", "11-22", "12-6", "12-21"],    ]

    static func solarTerm(year: Int, month: Int, day: Int) -> String? {
        // 表外年份用相邻年份近似（节气日期逐年只差一两天）
        let y = min(2040, max(2020, year))
        guard let list = termTable[y] else { return nil }
        let key = "\(month)-\(day)"
        if let idx = list.firstIndex(of: key) { return termNames[idx] }
        return nil
    }

    static func festival(info: (month: Int, day: Int, lunarMonth: Int, lunarDay: Int, weekday: Int, solarTerm: String?, isLeapMonth: Bool)) -> String? {
        // 农历节日（闰月不重复过节）
        if !info.isLeapMonth {
        if info.lunarMonth == 1 && info.lunarDay == 1 { return "春节" }
        if info.lunarMonth == 1 && info.lunarDay == 15 { return "元宵节" }
        if info.lunarMonth == 5 && info.lunarDay == 5 { return "端午节" }
        if info.lunarMonth == 7 && info.lunarDay == 7 { return "七夕" }
        if info.lunarMonth == 8 && info.lunarDay == 15 { return "中秋节" }
        if info.lunarMonth == 9 && info.lunarDay == 9 { return "重阳节" }
        if info.lunarMonth == 12 && info.lunarDay == 8 { return "腊八节" }
        }
        // 公历节日
        switch (info.month, info.day) {
        case (1, 1): return "元旦"
        case (2, 14): return "情人节"
        case (3, 8): return "妇女节"
        case (3, 12): return "植树节"
        case (4, 1): return "愚人节"
        case (5, 1): return "劳动节"
        case (5, 4): return "青年节"
        case (6, 1): return "儿童节"
        case (7, 1): return "建党节"
        case (8, 1): return "建军节"
        case (9, 10): return "教师节"
        case (10, 1): return "国庆节"
        case (12, 24): return "平安夜"
        case (12, 25): return "圣诞节"
        case (12, 31): return "跨年夜"
        default: break
        }
        if info.solarTerm == "清明" { return "清明节" }
        if info.solarTerm == "冬至" { return "冬至" }
        // 母亲节：5月第二个星期日；父亲节：6月第三个星期日
        if info.month == 5 && info.weekday == 1 && info.day >= 8 && info.day <= 14 { return "母亲节" }
        if info.month == 6 && info.weekday == 1 && info.day >= 15 && info.day <= 21 { return "父亲节" }
        return nil
    }

    static func info(for date: Date) -> DayInfo {
        let g = gregorian
        let y = g.component(.year, from: date)
        let m = g.component(.month, from: date)
        let d = g.component(.day, from: date)
        let wd = g.component(.weekday, from: date)
        let c = chinese
        let lm = c.component(.month, from: date)
        let ld = c.component(.day, from: date)
        let leap = c.dateComponents([.month], from: date).isLeapMonth ?? false
        let term = solarTerm(year: y, month: m, day: d)
        var fest = festival(info: (m, d, lm, ld, wd, term, leap))
        // 除夕：农历腊月最后一天（次日是正月初一）
        if fest == nil, let next = g.date(byAdding: .day, value: 1, to: date) {
            let nm = c.component(.month, from: next)
            let nd = c.component(.day, from: next)
            if lm == 12 && nm == 1 && nd == 1 { fest = "除夕" }
        }
        return DayInfo(date: g.startOfDay(for: date), year: y, month: m, day: d, weekday: wd,
                       lunarMonth: lm, lunarDay: ld, isLeapMonth: leap, solarTerm: term, festival: fest)
    }

    static func daysInMonth(year: Int, month: Int) -> [DayInfo] {
        let g = gregorian
        guard let first = g.date(from: DateComponents(year: year, month: month, day: 1)),
              let range = g.range(of: .day, in: .month, for: first) else { return [] }
        return range.compactMap { d in
            g.date(from: DateComponents(year: year, month: month, day: d)).map { info(for: $0) }
        }
    }

    static func firstWeekday(year: Int, month: Int) -> Int {
        let g = gregorian
        guard let first = g.date(from: DateComponents(year: year, month: month, day: 1)) else { return 1 }
        return g.component(.weekday, from: first)
    }
}

enum LyricPicker {
    /// 每日一句：节日/节气优先呼应，其余按日期确定性轮换（同日同句，次日不同）
    static func pick(for info: DayInfo, singer: Singer = .eason) -> (song: Song, segment: String, reason: String) {
        let songs = SongData.songs(for: singer)
        if let fest = info.festival {
            let key = fest.replacingOccurrences(of: "节", with: "")
            if let s = songs.first(where: { $0.tags.contains(fest) || $0.tags.contains(key) }) {
                return (s, segment(of: s, info: info), fest)
            }
        }
        if let term = info.solarTerm, let s = songs.first(where: { $0.tags.contains(term) }) {
            return (s, segment(of: s, info: info), term)
        }
        // 季节呼应
        let season: String
        switch info.month {
        case 3...5: season = "春天"
        case 6...8: season = "夏天"
        case 9...11: season = "秋天"
        default: season = "冬天"
        }
        let pool = songs.filter { $0.tags.contains(season) }
        let singerOffset = (Singer.allCases.firstIndex(of: singer) ?? 0) * 7919
        let seed = info.year * 372 + info.month * 31 + info.day + singerOffset
        if !pool.isEmpty && seed % 3 == 0 {
            let s = pool[seed % pool.count]
            return (s, segment(of: s, info: info), season)
        }
        let s = songs[seed % songs.count]
        return (s, segment(of: s, info: info), info.weekdayName)
    }

    static func segment(of song: Song, info: DayInfo) -> String {
        guard !song.segments.isEmpty else { return song.title }
        let seed = info.year * 372 + info.month * 31 + info.day
        return song.segments[abs(seed) % song.segments.count]
    }
}

// MARK: - 生日 / 纪念日专属歌词与倒计时（App 与小组件共用同一套）

enum SpecialDayCore {
    /// 专属歌词：生日优先挑带「生日」标签的歌，纪念日挑「时间 / 回忆 / 朋友」；
    /// 同一天同一歌手稳定不变，换歌手换一首。
    static func lyric(name: String, kind: String, info: DayInfo, singer: Singer) -> (song: Song, segment: String) {
        let songs = SongData.songs(for: singer)
        let wantedTags = kind == "生日" ? ["生日"] : ["时间", "回忆", "朋友"]
        let pool = songs.filter { song in wantedTags.contains { song.tags.contains($0) } }
        let candidates = pool.isEmpty ? songs : pool
        let singerOffset = (Singer.allCases.firstIndex(of: singer) ?? 0) * 104729
        let seed = info.year * 372 + info.month * 31 + info.day + singerOffset
            + name.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        let song = candidates[Int(seed.magnitude) % candidates.count]
        return (song, LyricPicker.segment(of: song, info: info))
    }

    /// 把月 / 日夹到真实存在的日期（2 月 31 日 -> 2 月 29 日，4 月 31 日 -> 4 月 30 日）
    static func normalized(month: Int, day: Int) -> (month: Int, day: Int) {
        let m = min(12, max(1, month))
        let maxDay = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1]
        return (m, min(maxDay, max(1, day)))
    }

    /// 下一次到来的日期与剩余天数（今天就是这一天时为 0）。
    /// 2 月 29 日在平年落在 2 月 28 日。
    static func nextOccurrence(month: Int, day: Int, from date: Date) -> (date: Date, daysLeft: Int) {
        let cal = CalendarEngine.gregorian
        let normalizedDate = normalized(month: month, day: day)
        let m = normalizedDate.month
        let wantedDay = normalizedDate.day
        let today = cal.startOfDay(for: date)
        for yearOffset in 0...1 {
            let year = cal.component(.year, from: today) + yearOffset
            guard let first = cal.date(from: DateComponents(year: year, month: m, day: 1)),
                  let range = cal.range(of: .day, in: .month, for: first) else { continue }
            let d = min(range.count, wantedDay)
            guard let target = cal.date(from: DateComponents(year: year, month: m, day: d)) else { continue }
            let start = cal.startOfDay(for: target)
            if start >= today {
                let left = cal.dateComponents([.day], from: today, to: start).day ?? 0
                return (start, left)
            }
        }
        return (today, 0)
    }
}
