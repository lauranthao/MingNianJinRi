import SwiftUI

struct HomeView: View {
    @EnvironmentObject var singerStore: SingerStore
    @EnvironmentObject var favorites: FavoritesStore
    @EnvironmentObject var player: PreviewPlayer
    @EnvironmentObject var specialDays: SpecialDaysStore
    @State private var displayYear: Int
    @State private var displayMonth: Int
    @State private var selected: DayInfo?
    @State private var showPicker = false
    @State private var flipped = false
    @State private var segmentIndex = 0
    @State private var todayInfo: DayInfo
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let t = CalendarEngine.info(for: Date())
        _displayYear = State(initialValue: t.year)
        _displayMonth = State(initialValue: t.month)
        _todayInfo = State(initialValue: t)
    }

    /// 跨零点或从后台回来时刷新「今天」，月历若正停在旧的当月也跟着走
    private func refreshToday() {
        let now = CalendarEngine.info(for: Date())
        guard now.year != todayInfo.year || now.month != todayInfo.month || now.day != todayInfo.day else { return }
        let wasShowingTodayMonth = displayYear == todayInfo.year && displayMonth == todayInfo.month
        todayInfo = now
        if wasShowingTodayMonth {
            displayYear = now.year
            displayMonth = now.month
        }
        let pick = LyricPicker.pick(for: now, singer: singerStore.singer)
        segmentIndex = pick.song.segments.firstIndex(of: pick.segment) ?? 0
        flipped = false
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
            ZStack {
                PaperBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        header
                        SingerSwitcher()
                        ForEach(specialDays.matching(year: todayInfo.year, month: todayInfo.month, day: todayInfo.day)) { special in
                            SpecialDayBanner(special: special, info: todayInfo, singer: singerStore.singer)
                        }
                        // 大屏双栏：左今日歌词卡，右月历；
                        // 中等宽度单栏居中限宽，手机原样。
                        if geo.size.width >= 880 {
                            HStack(alignment: .top, spacing: 24) {
                                todayCard
                                    .frame(maxWidth: .infinity)
                                VStack(alignment: .leading, spacing: 14) {
                                    monthHeader
                                    weekdayRow
                                    monthGrid(cellHeight: 68)
                                    footerNote
                                }
                                .frame(width: geo.size.width * 0.44)
                            }
                        } else {
                            todayCard
                            monthHeader
                            weekdayRow
                            monthGrid(cellHeight: geo.size.width >= 700 ? 64 : 58)
                            footerNote
                        }
                    }
                    .frame(maxWidth: geo.size.width >= 880 ? .infinity : (geo.size.width >= 700 ? 720 : .infinity))
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, geo.size.width >= 700 ? 28 : 20)
                    .padding(.bottom, 28)
                }
            }
            }
            .navigationBarHidden(true)
            .sheet(item: $selected) { info in
                DayDetailView(info: info, singer: singerStore.singer)
                    .environmentObject(favorites)
                    .environmentObject(singerStore)
                    .environmentObject(player)
                    .environmentObject(specialDays)
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { refreshToday() }
            }
            .onAppear {
                refreshToday()
                let pick = LyricPicker.pick(for: todayInfo, singer: singerStore.singer)
                segmentIndex = pick.song.segments.firstIndex(of: pick.segment) ?? 0
            }
            .onChange(of: singerStore.singer) { _, newSinger in
                let pick = LyricPicker.pick(for: todayInfo, singer: newSinger)
                segmentIndex = pick.song.segments.firstIndex(of: pick.segment) ?? 0
                flipped = false
            }
            .sheet(isPresented: $showPicker) {
                YearMonthPicker(year: $displayYear, month: $displayMonth)
                    .presentationDetents([.height(340)])
            }
        }
    }

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text("明年今日")
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text(singerStore.singer.tagline)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            TapeSticker(text: "\(todayInfo.year) · \(todayInfo.month).\(todayInfo.day)")
        }
        .padding(.top, 12)
    }

    private var todayCard: some View {
        let pick = LyricPicker.pick(for: todayInfo, singer: singerStore.singer)
        let segments = pick.song.segments
        let shown = segments.isEmpty ? pick.song.title : segments[abs(segmentIndex) % segments.count]
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("\(todayInfo.month)月\(todayInfo.day)日")
                    .font(.system(size: 30, weight: .black, design: .rounded))
                Text(todayInfo.weekdayName)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.orange)
                Spacer()
                HeartButton(songID: pick.song.id, size: 22)
            }
            .foregroundStyle(Theme.ink)
            Text("农历\(todayInfo.lunarText)" + (todayInfo.occasionText.map { " · \($0)" } ?? ""))
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.muted)

            // 点歌名卡片翻同歌多段
            Button {
                guard !segments.isEmpty else { return }
                withAnimation(.easeInOut(duration: 0.45)) {
                    flipped.toggle()
                    segmentIndex = (segmentIndex + 1) % segments.count
                }
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    Text("「\(shown)」")
                        .font(.system(size: 27, weight: .black, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.leading)
                        .rotation3DEffect(.degrees(flipped ? 360 : 0), axis: (x: 1, y: 0, z: 0))
                    HStack(spacing: 6) {
                        Text("《\(pick.song.title)》")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Theme.orange)
                        Text("· \(pick.reason) · 点卡片翻下一段 \(segments.isEmpty ? 0 : segmentIndex % segments.count + 1)/\(segments.count)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Theme.muted)
                        Spacer()
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .foregroundStyle(Theme.muted)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .background(Theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])))
            }
            .buttonStyle(.plain)

            HStack(spacing: 14) {
                PlayButton(song: pick.song, size: 46)
                VStack(alignment: .leading, spacing: 1) {
                    Text("放这一首")
                        .font(.system(size: 15, weight: .black, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Text("官方 30 秒试听")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                AppleMusicButton(song: pick.song)
            }
            Button {
                selected = todayInfo
            } label: {
                Text("拆开这一句 →")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.onInk)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(Theme.ink)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.line, lineWidth: 1))
    }

    private var monthHeader: some View {
        HStack(spacing: 14) {
            Button { shiftMonth(-1) } label: {
                Image(systemName: "chevron.left").font(.system(size: 18, weight: .black))
            }
            Button { showPicker = true } label: {
                Text("\(displayYear)年\(displayMonth)月")
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Image(systemName: "chevron.down").font(.system(size: 13, weight: .black)).foregroundStyle(Theme.orange)
            }
            Button { shiftMonth(1) } label: {
                Image(systemName: "chevron.right").font(.system(size: 18, weight: .black))
            }
            Spacer()
            Button {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                    displayYear = todayInfo.year
                    displayMonth = todayInfo.month
                }
            } label: {
                Text("今天")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Theme.orange)
                    .clipShape(Capsule())
            }
        }
        .foregroundStyle(Theme.ink)
        .buttonStyle(.plain)
    }

    private var weekdayRow: some View {
        HStack(spacing: 0) {
            ForEach(["日", "一", "二", "三", "四", "五", "六"], id: \.self) { w in
                Text(w)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(w == "日" || w == "六" ? Theme.orange : Theme.muted)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func monthGrid(cellHeight: CGFloat) -> some View {
        let days = CalendarEngine.daysInMonth(year: displayYear, month: displayMonth)
        let lead = CalendarEngine.firstWeekday(year: displayYear, month: displayMonth) - 1
        let cells: [DayInfo?] = Array(repeating: nil, count: lead) + days.map { Optional($0) }
        let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
        return LazyVGrid(columns: columns, spacing: 6) {
            ForEach(Array(cells.enumerated()), id: \.offset) { _, cell in
                if let info = cell {
                    DayCell(info: info, isToday: isSameDay(info, todayInfo),
                            isSpecial: !specialDays.matching(year: info.year, month: info.month, day: info.day).isEmpty,
                            height: cellHeight) {
                        selected = info
                    }
                } else {
                    Color.clear.frame(height: cellHeight)
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 40).onEnded { v in
                if v.translation.width < -40 { shiftMonth(1) }
                if v.translation.width > 40 { shiftMonth(-1) }
            }
        )
    }

    private var footerNote: some View {
        Text("点任意日期，拆开那一天的歌词。歌词为短句精选，封面为原创涂鸦。")
            .font(.system(size: 12))
            .foregroundStyle(Theme.muted)
            .padding(.top, 4)
    }

    private func isSameDay(_ a: DayInfo, _ b: DayInfo) -> Bool {
        a.year == b.year && a.month == b.month && a.day == b.day
    }

    private func shiftMonth(_ delta: Int) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            var y = displayYear
            var m = displayMonth + delta
            while m < 1 { m += 12; y -= 1 }
            while m > 12 { m -= 12; y += 1 }
            displayYear = y
            displayMonth = m
        }
    }
}

extension DayInfo: Identifiable {
    var id: String { "\(year)-\(month)-\(day)" }
}

struct DayCell: View {
    let info: DayInfo
    let isToday: Bool
    var isSpecial = false
    var height: CGFloat = 58
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 1) {
                Text("\(info.day)")
                    .font(.system(size: 19, weight: isToday ? .black : .bold, design: .rounded))
                    .foregroundStyle(isToday ? .white : (info.weekday == 1 || info.weekday == 7 ? Theme.orange : Theme.ink))
                Text(isSpecial ? "专属日" : (info.festival ?? info.solarTerm ?? info.lunarShort))
                    .font(.system(size: 10, weight: (info.festival != nil || info.solarTerm != nil) ? .bold : .regular))
                    .foregroundStyle(isToday ? .white.opacity(0.9) : ((isSpecial || info.festival != nil || info.solarTerm != nil) ? Theme.orange : Theme.muted))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(isToday ? Theme.orange : Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isToday ? Theme.orange : Theme.line.opacity(0.6), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct YearMonthPicker: View {
    @Binding var year: Int
    @Binding var month: Int
    @Environment(\.dismiss) var dismiss
    var body: some View {
        ZStack {
            Theme.paper.ignoresSafeArea()
            VStack(spacing: 10) {
                Text("选年月")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.ink)
                HStack(spacing: 0) {
                    Picker("年", selection: $year) {
                        ForEach(1990...2060, id: \.self) { y in Text("\(y)年").tag(y) }
                    }
                    .pickerStyle(.wheel)
                    Picker("月", selection: $month) {
                        ForEach(1...12, id: \.self) { m in Text("\(m)月").tag(m) }
                    }
                    .pickerStyle(.wheel)
                }
                .frame(height: 190)
                Button {
                    dismiss()
                } label: {
                    Text("就这一月")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 11)
                        .background(Theme.orange)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding()
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
    }
}
