import WidgetKit
import SwiftUI

struct MingEntry: TimelineEntry {
    let date: Date
    let info: DayInfo
    let songTitle: String
    let segment: String
    let reason: String
}

struct MingProvider: TimelineProvider {
    func placeholder(in context: Context) -> MingEntry { entry(for: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (MingEntry) -> Void) {
        completion(entry(for: Date()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<MingEntry>) -> Void) {
        let cal = CalendarEngine.gregorian
        let now = Date()
        var entries: [MingEntry] = [entry(for: now)]
        // 预生成未来 7 天，每天零点换一句
        for offset in 1...7 {
            if let day = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: now)) {
                entries.append(entry(for: day))
            }
        }
        let next = cal.date(byAdding: .day, value: 8, to: cal.startOfDay(for: now)) ?? now.addingTimeInterval(86400)
        completion(Timeline(entries: entries, policy: .after(next)))
    }
    private func entry(for date: Date) -> MingEntry {
        let info = CalendarEngine.info(for: date)
        // 无 App Group 读不到 App 内歌手选择，小组件固定默认陈奕迅
        let pick = LyricPicker.pick(for: info, singer: .eason)
        return MingEntry(date: date, info: info, songTitle: pick.song.title, segment: pick.segment, reason: pick.reason)
    }
}

struct MingWidgetView: View {
    var entry: MingEntry
    @Environment(\.widgetFamily) var family

    private let paper = Color(red: 0.98, green: 0.96, blue: 0.91)
    private let ink = Color(red: 0.12, green: 0.11, blue: 0.10)
    private let orange = Color(red: 0.94, green: 0.45, blue: 0.12)
    private let muted = Color(red: 0.45, green: 0.42, blue: 0.38)

    var body: some View {
        VStack(alignment: .leading, spacing: family == .systemSmall ? 5 : 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(entry.info.month).\(entry.info.day)")
                    .font(.system(size: family == .systemSmall ? 26 : 32, weight: .black, design: .rounded))
                    .foregroundStyle(ink)
                Text(entry.info.weekdayName)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(orange)
                Spacer()
                Text("明年今日")
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(orange)
                    .rotationEffect(.degrees(-3))
            }
            Text("农历\(entry.info.lunarText)" + (entry.info.solarTerm.map { " · \($0)" } ?? "") + (entry.info.festival.map { " · \($0)" } ?? ""))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(muted)
                .lineLimit(1)
            Spacer(minLength: 0)
            Text("「\(entry.segment)」")
                .font(.system(size: family == .systemSmall ? 17 : 21, weight: .black, design: .rounded))
                .foregroundStyle(ink)
                .lineLimit(3)
                .minimumScaleFactor(0.8)
            Text("《\(entry.songTitle)》· 陈奕迅 · \(entry.reason)")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(orange)
                .lineLimit(1)
        }
        .padding(family == .systemSmall ? 12 : 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(paper, for: .widget)
    }
}

@main
struct MingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MingNianJinRiWidget", provider: MingProvider()) { entry in
            MingWidgetView(entry: entry)
        }
        .configurationDisplayName("明年今日")
        .description("每日一句歌词，配公历、农历、节气与节日。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
