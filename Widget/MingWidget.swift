import WidgetKit
import SwiftUI
import UIKit
import AppIntents

// MARK: - 共用样式

enum WidgetStyle {
    static func dynamic(light: (Double, Double, Double),
                        dark: (Double, Double, Double)) -> Color {
        Color(uiColor: UIColor { trait in
            let c = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        })
    }
    static var paperTop: Color { dynamic(light: (0.99, 0.97, 0.92), dark: (0.13, 0.11, 0.10)) }
    static var paperBottom: Color { dynamic(light: (0.96, 0.92, 0.85), dark: (0.08, 0.07, 0.06)) }
    static var ink: Color { dynamic(light: (0.12, 0.11, 0.10), dark: (0.95, 0.92, 0.86)) }
    static var muted: Color { dynamic(light: (0.45, 0.42, 0.38), dark: (0.68, 0.64, 0.58)) }
    static var line: Color { dynamic(light: (0.12, 0.11, 0.10), dark: (0.95, 0.92, 0.86)).opacity(0.16) }
    static let orange = Color(red: 0.94, green: 0.45, blue: 0.12)

    static var paperGradient: LinearGradient {
        LinearGradient(colors: [paperTop, paperBottom], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

private func shortSegment(_ segment: String, max: Int) -> String {
    segment.count <= max ? segment : String(segment.prefix(max)) + "…"
}

// MARK: - 每日歌词小组件

struct MingEntry: TimelineEntry {
    let date: Date
    let info: DayInfo
    let singerName: String
    let singerRaw: String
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
        for offset in 1...7 {
            if let day = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: now)) {
                entries.append(entry(for: day))
            }
        }
        let next = cal.date(byAdding: .day, value: 8, to: cal.startOfDay(for: now)) ?? now.addingTimeInterval(86400)
        completion(Timeline(entries: entries, policy: .after(next)))
    }
    private func entry(for date: Date) -> MingEntry {
        entry(for: date, singer: SharedSingerSelection.load())
    }
    func entry(for date: Date, singer: Singer) -> MingEntry {
        let info = CalendarEngine.info(for: date)
        // 跟随 App 设置里选择的歌手（App Group 共享容器，读不到默认陈奕迅）。
        // 注意：保持 StaticConfiguration，不要改成 AppIntentConfiguration——
        // 已放桌面的旧小组件无法迁移配置类型，改了会直接空白（build17 教训）。
        let pick = LyricPicker.pick(for: info, singer: singer)
        return MingEntry(date: date, info: info, singerName: singer.name, singerRaw: singer.rawValue, songTitle: pick.song.title, segment: pick.segment, reason: pick.reason)
    }
}

struct MingWidgetView: View {
    var entry: MingEntry
    @Environment(\.widgetFamily) var family

    private var lunarLine: String {
        "农历\(entry.info.lunarText)"
            + (entry.info.occasionText.map { " · \($0)" } ?? "")
    }

    private var englishName: String {
        switch entry.singerRaw {
        case "eason": return "EASON CHAN"
        case "jacky": return "JACKY CHEUNG"
        case "ronald": return "RONALD CHENG"
        case "leslie": return "LESLIE CHEUNG"
        case "gareth": return "GARETH.T"
        case "joker": return "JOKER XUE"
        case "jason": return "JASON ZHANG"
        case "dean": return "DEAN TING"
        case "ronghao": return "LI RONGHAO"
        case "eric": return "ERIC CHOU"
        default: return "MING NIAN JIN RI"
        }
    }

    // 右侧歌手肖像（照真实写真重画的墨线图，随设置歌手变化）
    private func portrait(height: CGFloat) -> some View {
        Image("cover-\(entry.singerRaw)-a")
            .resizable()
            .scaledToFit()
            .frame(height: height)
            .accessibilityHidden(true)
    }

    // 日期头：左大日期数字 + 月 星期 节气(橙) / 农历
    private func dateHeader(daySize: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("\(entry.info.day)")
                .font(.system(size: daySize, weight: .black, design: .rounded))
                .foregroundStyle(WidgetStyle.ink)
                .lineLimit(1)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("\(entry.info.month) 月")
                    Text(entry.info.weekdayName)
                    if let occasion = entry.info.occasionText {
                        Text(occasion).foregroundStyle(WidgetStyle.orange)
                    }
                }
                .font(.system(size: daySize * 0.34, weight: .bold))
                .foregroundStyle(WidgetStyle.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                Text("农历\(entry.info.lunarText)")
                    .font(.system(size: daySize * 0.3, weight: .medium))
                    .foregroundStyle(WidgetStyle.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.top, daySize * 0.14)
        }
    }

    // 底部出处：橙色声波 + 歌手 · 歌名
    private func credit(size: CGFloat) -> some View {
        HStack(spacing: 5) {
            Image(systemName: "waveform")
                .font(.system(size: size, weight: .black))
                .foregroundStyle(WidgetStyle.orange)
            Text("\(entry.singerName) · \(entry.songTitle)")
                .font(.system(size: size, weight: .bold))
                .foregroundStyle(WidgetStyle.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular: accessoryCircular
            case .accessoryRectangular: accessoryRectangular
            case .accessoryInline:
                Text("\(entry.info.month).\(entry.info.day) 「\(shortSegment(entry.segment, max: 12))」")
                    .containerBackground(for: .widget) { Color.clear }
            case .systemMedium: medium
            case .systemLarge, .systemExtraLarge: large
            default: small
            }
        }
        .widgetURL(URL(string: "mingnianjinri://today"))
        .accessibilityLabel("\(entry.info.month)月\(entry.info.day)日，\(entry.segment)，出自\(entry.singerName)《\(entry.songTitle)》")
    }

    // MARK: 桌面小
    private var small: some View {
        VStack(alignment: .leading, spacing: 4) {
            dateHeader(daySize: 34)
            Spacer(minLength: 2)
            Text(entry.segment)
                .font(.system(size: 17, weight: .black, design: .rounded))
                .foregroundStyle(WidgetStyle.ink)
                .lineLimit(3)
                .minimumScaleFactor(0.72)
                .fixedSize(horizontal: false, vertical: true)
            credit(size: 11)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .overlay(alignment: .bottomTrailing) {
            portrait(height: 62).opacity(0.9).padding(.trailing, 6)
        }
        .containerBackground(WidgetStyle.paperGradient, for: .widget)
    }

    // MARK: 桌面中（照参考版式：左大日期+歌词，右歌手肖像）
    private var medium: some View {
        HStack(alignment: .top, spacing: 6) {
            VStack(alignment: .leading, spacing: 5) {
                dateHeader(daySize: 46)
                Spacer(minLength: 2)
                Text(entry.segment)
                    .font(.system(size: 21, weight: .black, design: .rounded))
                    .foregroundStyle(WidgetStyle.ink)
                    .lineLimit(3)
                    .minimumScaleFactor(0.7)
                    .fixedSize(horizontal: false, vertical: true)
                credit(size: 12.5)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: 2) {
                Text(englishName)
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .foregroundStyle(WidgetStyle.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                portrait(height: 104)
            }
            .frame(width: 96, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(WidgetStyle.paperGradient, for: .widget)
    }

    // MARK: 桌面大
    private var large: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 6) {
                dateHeader(daySize: 58)
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(englishName)
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundStyle(WidgetStyle.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    portrait(height: 128)
                }
            }
            Spacer(minLength: 0)
            Text(entry.segment)
                .font(.system(size: 30, weight: .black, design: .rounded))
                .foregroundStyle(WidgetStyle.ink)
                .lineLimit(5)
                .minimumScaleFactor(0.7)
            credit(size: 14)
            Text("每天一句歌词，陪你过日子")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(WidgetStyle.muted)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(WidgetStyle.paperGradient, for: .widget)
    }

    // MARK: 锁屏
    private var accessoryCircular: some View {
        VStack(spacing: 0) {
            Image(systemName: "music.note")
                .font(.system(size: 11, weight: .black))
            Text("\(entry.info.month).\(entry.info.day)")
                .font(.system(size: 16, weight: .black, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(entry.info.weekdayName)
                .font(.system(size: 8.5, weight: .bold))
        }
        .widgetAccentable()
        .containerBackground(for: .widget) { Color.clear }
    }

    private var accessoryRectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 5) {
                Text("\(entry.info.month).\(entry.info.day) \(entry.info.weekdayName)")
                    .font(.system(size: 12.5, weight: .black, design: .rounded))
                Text("农历\(entry.info.lunarText)")
                    .font(.system(size: 10.5, weight: .medium))
                    .opacity(0.75)
                    .lineLimit(1)
            }
            Text("「\(entry.segment)」")
                .font(.system(size: 14.5, weight: .black, design: .rounded))
                .lineLimit(2)
                .minimumScaleFactor(0.78)
            Text("《\(entry.songTitle)》· \(entry.singerName)")
                .font(.system(size: 10.5, weight: .bold))
                .opacity(0.8)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetAccentable()
        .containerBackground(for: .widget) { Color.clear }
    }
}

struct MingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MingNianJinRiWidget", provider: MingProvider()) { entry in
            MingWidgetView(entry: entry)
        }
        .configurationDisplayName("明年今日")
        .description("每日一句歌词，配公历、农历、节气与节日。歌手跟随 App 设置里的选择。桌面与锁屏都能放。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge,
                            .accessoryCircular, .accessoryRectangular, .accessoryInline])
        .contentMarginsDisabled()
    }
}


// MARK: - 每日歌词小组件（选歌手版）
// 自签工具常剥掉 App Group 共享容器，上面那个静态小组件就读不到 App
// 设置里的歌手、一直停在陈奕迅。这个是全新 kind 的可配置小组件：
// 添加后长按 → 编辑直接选歌手，不依赖共享容器，一定生效。
// 不要改上面 MingWidget 的 kind/配置类型（已放桌面的会空白）。

enum SingerOption: String, AppEnum {
    case eason, jacky, ronald, leslie, gareth, joker, jason, dean, ronghao, eric
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "歌手"
    static var caseDisplayRepresentations: [SingerOption: DisplayRepresentation] = [
        .eason: "陈奕迅", .jacky: "张学友", .ronald: "郑中基", .leslie: "张国荣",
        .gareth: "汤令山", .joker: "薛之谦", .jason: "张杰", .dean: "丁世光",
        .ronghao: "李荣浩", .eric: "周兴哲",
    ]
    var singer: Singer { Singer(rawValue: rawValue) ?? .eason }
}

struct SingerIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "每日歌词 · 选歌手"
    static var description = IntentDescription("选一位歌手，小组件每天显示他的一句歌词。")
    @Parameter(title: "歌手", default: .eason)
    var singer: SingerOption
    init() {}
}

struct SingerProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> MingEntry {
        MingProvider().entry(for: Date(), singer: .eason)
    }
    func snapshot(for configuration: SingerIntent, in context: Context) async -> MingEntry {
        MingProvider().entry(for: Date(), singer: configuration.singer.singer)
    }
    func timeline(for configuration: SingerIntent, in context: Context) async -> Timeline<MingEntry> {
        let cal = CalendarEngine.gregorian
        let now = Date()
        let singer = configuration.singer.singer
        var entries: [MingEntry] = [MingProvider().entry(for: now, singer: singer)]
        for offset in 1...7 {
            if let day = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: now)) {
                entries.append(MingProvider().entry(for: day, singer: singer))
            }
        }
        let next = cal.date(byAdding: .day, value: 8, to: cal.startOfDay(for: now)) ?? now.addingTimeInterval(86400)
        return Timeline(entries: entries, policy: .after(next))
    }
}

struct MingSingerWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "MingNianJinRiSingerWidget",
                               intent: SingerIntent.self,
                               provider: SingerProvider()) { entry in
            MingWidgetView(entry: entry)
        }
        .configurationDisplayName("每日歌词 · 选歌手")
        .description("添加后长按小组件，编辑里选歌手。桌面与锁屏都能放。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge,
                            .accessoryCircular, .accessoryRectangular, .accessoryInline])
        .contentMarginsDisabled()
    }
}

// MARK: - 生日 / 纪念日小组件（长按编辑填名字与日期）

enum SpecialKindOption: String, AppEnum {
    case birthday
    case anniversary
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "类型"
    static var caseDisplayRepresentations: [SpecialKindOption: DisplayRepresentation] = [
        .birthday: "生日",
        .anniversary: "纪念日",
    ]
    var label: String { self == .birthday ? "生日" : "纪念日" }
    var icon: String { self == .birthday ? "gift.fill" : "heart.fill" }
}

struct SpecialDayIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "生日 · 纪念日"
    static var description = IntentDescription("自动显示 App 里最近的生日或纪念日；长按编辑填名字和日期可指定某一个。")

    @Parameter(title: "名字", default: "")
    var name: String
    @Parameter(title: "类型", default: .anniversary)
    var kind: SpecialKindOption
    @Parameter(title: "月", default: 1)
    var month: Int
    @Parameter(title: "日", default: 1)
    var day: Int
    @Parameter(title: "年份（0 为不记）", default: 0)
    var year: Int
    init() {}
}

struct SpecialEntry: TimelineEntry {
    let date: Date
    let name: String
    let kind: SpecialKindOption
    let month: Int
    let day: Int
    let daysLeft: Int
    let weekday: String
    let ordinalText: String?
    let elapsedDays: Int?
    let singerName: String
    let songTitle: String
    let segment: String

    var isConfigured: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }
    var title: String { kind == .birthday ? "\(name)的生日" : "\(name)纪念日" }
    var countdownText: String { daysLeft == 0 ? "就是今天" : daysLeft == 1 ? "就是明天" : "还有 \(daysLeft) 天" }
    var dateLine: String {
        var parts = ["\(month)月\(day)日 · \(weekday)"]
        if let ordinalText { parts.append(ordinalText) }
        if let elapsedDays { parts.append("第 \(elapsedDays) 天") }
        return parts.joined(separator: " · ")
    }
}

struct SpecialProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> SpecialEntry {
        entry(for: Date(), configuration: SpecialDayIntent())
    }
    func snapshot(for configuration: SpecialDayIntent, in context: Context) async -> SpecialEntry {
        entry(for: Date(), configuration: configuration)
    }
    func timeline(for configuration: SpecialDayIntent, in context: Context) async -> Timeline<SpecialEntry> {
        let cal = CalendarEngine.gregorian
        let now = Date()
        var entries: [SpecialEntry] = [entry(for: now, configuration: configuration)]
        for offset in 1...14 {
            if let day = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: now)) {
                entries.append(entry(for: day, configuration: configuration))
            }
        }
        let next = cal.date(byAdding: .day, value: 15, to: cal.startOfDay(for: now)) ?? now.addingTimeInterval(86400)
        return Timeline(entries: entries, policy: .after(next))
    }
    private func entry(for date: Date, configuration: SpecialDayIntent) -> SpecialEntry {
        // 长按手填了名字就用手填的；没填则自动读 App 里最近的一个
        // 生日 / 纪念日（App 增删改与启动时写进共享容器）。
        // 注意：不要改 SpecialDayIntent 的参数形状，旧小组件会空白。
        let manualName = configuration.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let shared = manualName.isEmpty ? SharedSpecialDays.nearest(from: date) : nil
        let name = shared?.name ?? manualName
        let kind: SpecialKindOption = shared.map { $0.kind == "生日" ? .birthday : .anniversary }
            ?? configuration.kind
        let year = shared.map { $0.year ?? 0 } ?? configuration.year
        let normalized = SpecialDayCore.normalized(month: shared?.month ?? configuration.month,
                                                   day: shared?.day ?? configuration.day)
        let month = normalized.month
        let day = normalized.day
        let next = SpecialDayCore.nextOccurrence(month: month, day: day, from: date)
        let targetInfo = CalendarEngine.info(for: next.date)
        // 专属歌词同样跟随 App 设置里选择的歌手
        let singer = SharedSingerSelection.load()
        let pick = SpecialDayCore.lyric(name: name.isEmpty ? "我们" : name,
                                        kind: kind.label,
                                        info: targetInfo, singer: singer)
        let cal = CalendarEngine.gregorian
        var ordinal: String? = nil
        var elapsed: Int? = nil
        if year > 0 {
            let n = cal.component(.year, from: next.date) - year
            if n > 0 {
                ordinal = kind == .birthday ? "\(n) 岁生日" : "第 \(n) 年"
            }
            if kind == .anniversary,
               let start = cal.date(from: DateComponents(year: year, month: month, day: day)) {
                let passed = cal.dateComponents([.day], from: cal.startOfDay(for: start),
                                                to: cal.startOfDay(for: date)).day ?? -1
                if passed >= 0 { elapsed = passed + 1 }
            }
        }
        return SpecialEntry(date: date, name: name, kind: kind,
                            month: month, day: day, daysLeft: next.daysLeft,
                            weekday: targetInfo.weekdayName,
                            ordinalText: ordinal, elapsedDays: elapsed,
                            singerName: singer.name,
                            songTitle: pick.song.title, segment: pick.segment)
    }
}

struct SpecialWidgetView: View {
    var entry: SpecialEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular: accessoryCircular
            case .accessoryRectangular: accessoryRectangular
            case .accessoryInline:
                Text(entry.isConfigured
                     ? "\(entry.title) \(entry.countdownText)"
                     : "纪念日未设置")
                    .containerBackground(for: .widget) { Color.clear }
            case .systemMedium: medium
            case .systemLarge, .systemExtraLarge: large
            default: small
            }
        }
        .widgetURL(URL(string: "mingnianjinri://special"))
        .accessibilityLabel(entry.isConfigured
                            ? "\(entry.title)，\(entry.countdownText)，专属歌词\(entry.segment)"
                            : "纪念日小组件未设置，先在 App 添加或长按编辑填名字和日期")
    }

    private var guide: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: "heart.fill")
                .font(.system(size: 20, weight: .black))
                .foregroundStyle(WidgetStyle.orange)
            Text("生日 · 纪念日")
                .font(.system(size: 16, weight: .black, design: .rounded))
                .foregroundStyle(WidgetStyle.ink)
            Text("先在 App 纪念日页添加\n或长按编辑填名字和日期")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(WidgetStyle.muted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var small: some View {
        Group {
            if entry.isConfigured {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 5) {
                        Image(systemName: entry.kind.icon)
                            .font(.system(size: 12, weight: .black))
                            .foregroundStyle(WidgetStyle.orange)
                        Text(entry.title)
                            .font(.system(size: 13, weight: .black, design: .rounded))
                            .foregroundStyle(WidgetStyle.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    Text(entry.dateLine)
                        .font(.system(size: 11, weight: .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(WidgetStyle.muted)
                    Spacer(minLength: 2)
                    if entry.daysLeft == 0 {
                        Text("就是今天")
                            .font(.system(size: 24, weight: .black, design: .rounded))
                            .foregroundStyle(WidgetStyle.orange)
                    } else {
                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                            Text("还有")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(WidgetStyle.muted)
                            Text("\(entry.daysLeft)")
                                .font(.system(size: 34, weight: .black, design: .rounded))
                                .foregroundStyle(WidgetStyle.orange)
                            Text("天")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(WidgetStyle.muted)
                        }
                    }
                    Text("「\(entry.segment)」")
                        .font(.system(size: 13.5, weight: .black, design: .rounded))
                        .foregroundStyle(WidgetStyle.ink)
                        .lineLimit(3)
                        .minimumScaleFactor(0.75)
                    Text("《\(entry.songTitle)》· \(entry.singerName)")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(WidgetStyle.orange)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            } else {
                guide
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(WidgetStyle.paperGradient, for: .widget)
    }

    private var medium: some View {
        Group {
            if entry.isConfigured {
                HStack(alignment: .top, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 5) {
                            Image(systemName: entry.kind.icon)
                                .font(.system(size: 13, weight: .black))
                                .foregroundStyle(WidgetStyle.orange)
                            Text(entry.title)
                                .font(.system(size: 15, weight: .black, design: .rounded))
                                .foregroundStyle(WidgetStyle.ink)
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                        }
                        Text(entry.dateLine)
                            .font(.system(size: 12, weight: .medium))
                            .lineLimit(2)
                            .minimumScaleFactor(0.85)
                            .foregroundStyle(WidgetStyle.muted)
                        Spacer(minLength: 0)
                        if entry.daysLeft == 0 {
                            Text("就是今天")
                                .font(.system(size: 26, weight: .black, design: .rounded))
                                .foregroundStyle(WidgetStyle.orange)
                        } else {
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                Text("还有")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(WidgetStyle.muted)
                                Text("\(entry.daysLeft)")
                                    .font(.system(size: 40, weight: .black, design: .rounded))
                                    .foregroundStyle(WidgetStyle.orange)
                                Text("天")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(WidgetStyle.muted)
                            }
                        }
                    }
                    .frame(width: 118, alignment: .leading)

                    Rectangle().fill(WidgetStyle.line).frame(width: 1)
                        .padding(.vertical, 2)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("专属歌词")
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(WidgetStyle.orange)
                            .rotationEffect(.degrees(-3))
                            .padding(.leading, 2)
                        Spacer(minLength: 0)
                        Text("「\(entry.segment)」")
                            .font(.system(size: 20, weight: .black, design: .rounded))
                            .foregroundStyle(WidgetStyle.ink)
                            .lineLimit(4)
                            .minimumScaleFactor(0.72)
                        Text("《\(entry.songTitle)》· \(entry.singerName)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(WidgetStyle.orange)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                guide
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(WidgetStyle.paperGradient, for: .widget)
    }

    private var large: some View {
        Group {
            if entry.isConfigured {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        Image(systemName: entry.kind.icon)
                            .font(.system(size: 16, weight: .black))
                            .foregroundStyle(WidgetStyle.orange)
                        Text(entry.title)
                            .font(.system(size: 22, weight: .black, design: .rounded))
                            .foregroundStyle(WidgetStyle.ink)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                        Spacer()
                        Text("专属歌词")
                            .font(.system(size: 12, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(WidgetStyle.orange)
                            .rotationEffect(.degrees(-3))
                            .padding(.trailing, 2)
                    }
                    Text(entry.dateLine)
                        .font(.system(size: 14, weight: .medium))
                        .lineLimit(1)
                        .foregroundStyle(WidgetStyle.muted)
                    Rectangle().fill(WidgetStyle.line).frame(height: 1)
                    Spacer(minLength: 0)
                    if entry.daysLeft == 0 {
                        Text("就是今天")
                            .font(.system(size: 42, weight: .black, design: .rounded))
                            .foregroundStyle(WidgetStyle.orange)
                    } else {
                        HStack(alignment: .firstTextBaseline, spacing: 5) {
                            Text("还有")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(WidgetStyle.muted)
                            Text("\(entry.daysLeft)")
                                .font(.system(size: 56, weight: .black, design: .rounded))
                                .foregroundStyle(WidgetStyle.orange)
                            Text("天")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(WidgetStyle.muted)
                        }
                    }
                    Text("「\(entry.segment)」")
                        .font(.system(size: 27, weight: .black, design: .rounded))
                        .foregroundStyle(WidgetStyle.ink)
                        .lineLimit(4)
                        .minimumScaleFactor(0.72)
                    Text("《\(entry.songTitle)》· \(entry.singerName)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(WidgetStyle.orange)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
            } else {
                guide
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(WidgetStyle.paperGradient, for: .widget)
    }

    private var accessoryCircular: some View {
        VStack(spacing: 0) {
            Image(systemName: entry.kind.icon)
                .font(.system(size: 11, weight: .black))
            if entry.isConfigured && entry.daysLeft > 0 {
                Text("\(entry.daysLeft)")
                    .font(.system(size: 17, weight: .black, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("天")
                    .font(.system(size: 8.5, weight: .bold))
            } else {
                Text(entry.isConfigured ? "今天" : "未设")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                Text("\(entry.month).\(entry.day)")
                    .font(.system(size: 9, weight: .bold))
            }
        }
        .widgetAccentable()
        .containerBackground(for: .widget) { Color.clear }
    }

    private var accessoryRectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 5) {
                Image(systemName: entry.kind.icon)
                    .font(.system(size: 11, weight: .black))
                Text(entry.isConfigured ? entry.title : "生日 · 纪念日")
                    .font(.system(size: 12.5, weight: .black, design: .rounded))
                    .lineLimit(1)
                Spacer(minLength: 0)
                Text(entry.isConfigured ? entry.countdownText : "未设置")
                    .font(.system(size: 12.5, weight: .black, design: .rounded))
                    .lineLimit(1)
            }
            Text(entry.isConfigured ? "「\(entry.segment)」" : "先在 App 添加纪念日")
                .font(.system(size: 14.5, weight: .black, design: .rounded))
                .lineLimit(2)
                .minimumScaleFactor(0.78)
            Text(entry.isConfigured
                 ? "\(entry.dateLine) · 《\(entry.songTitle)》"
                 : "倒计时 + 专属歌词")
                .font(.system(size: 10.5, weight: .bold))
                .opacity(0.8)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetAccentable()
        .containerBackground(for: .widget) { Color.clear }
    }
}

struct SpecialDayWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "MingNianJinRiSpecialWidget",
                               intent: SpecialDayIntent.self,
                               provider: SpecialProvider()) { entry in
            SpecialWidgetView(entry: entry)
        }
        .configurationDisplayName("生日 · 纪念日")
        .description("倒计时加专属歌词。自动显示 App 里最近的生日或纪念日；长按编辑填名字和日期可指定某一个。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge,
                            .accessoryCircular, .accessoryRectangular, .accessoryInline])
        .contentMarginsDisabled()
    }
}

@main
struct MingWidgetBundle: WidgetBundle {
    var body: some Widget {
        MingWidget()
        MingSingerWidget()
        SpecialDayWidget()
    }
}
