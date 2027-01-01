import WidgetKit
import SwiftUI
import UIKit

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

    // 跟随系统深色：浅色米白纸面，深色暖炭纸面
    private var paper: Color { Self.dynamic(light: (0.98, 0.96, 0.91), dark: (0.10, 0.09, 0.08)) }
    private var ink: Color { Self.dynamic(light: (0.12, 0.11, 0.10), dark: (0.95, 0.92, 0.86)) }
    private let orange = Color(red: 0.94, green: 0.45, blue: 0.12)
    private var muted: Color { Self.dynamic(light: (0.45, 0.42, 0.38), dark: (0.68, 0.64, 0.58)) }

    private static func dynamic(light: (Double, Double, Double),
                                dark: (Double, Double, Double)) -> Color {
        Color(uiColor: UIColor { trait in
            let c = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        })
    }

    var body: some View {
        switch family {
        case .accessoryCircular:
            accessoryCircular
        case .accessoryRectangular:
            accessoryRectangular
        case .accessoryInline:
            Text("\(entry.info.month).\(entry.info.day) 「\(entry.segment)」")
                .containerBackground(for: .widget) { Color.clear }
        default:
            systemWidget
        }
    }

    // MARK: - 锁屏小组件

    private var accessoryCircular: some View {
        VStack(spacing: 1) {
            Image(systemName: "music.note")
                .font(.system(size: 13, weight: .black))
            Text("\(entry.info.month).\(entry.info.day)")
                .font(.system(size: 17, weight: .black, design: .rounded))
            Text(entry.info.weekdayName)
                .font(.system(size: 9, weight: .bold))
        }
        .widgetAccentable()
        .containerBackground(for: .widget) { Color.clear }
    }

    private var accessoryRectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 5) {
                Text("\(entry.info.month).\(entry.info.day) \(entry.info.weekdayName)")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                Text("农历\(entry.info.lunarText)")
                    .font(.system(size: 11, weight: .medium))
                    .opacity(0.75)
            }
            Text("「\(entry.segment)」")
                .font(.system(size: 15, weight: .black, design: .rounded))
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text("《\(entry.songTitle)》· 陈奕迅")
                .font(.system(size: 11, weight: .bold))
                .opacity(0.8)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .widgetAccentable()
        .containerBackground(for: .widget) { Color.clear }
    }

    // MARK: - 桌面小组件

    private var systemWidget: some View {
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
        .description("每日一句歌词，配公历、农历、节气与节日。桌面与锁屏都能放。")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}
