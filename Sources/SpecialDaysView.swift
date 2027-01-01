import SwiftUI

// MARK: - 纪念日板块（独立一页，不再藏在设置里）

struct SpecialDaysView: View {
    @EnvironmentObject var specialDays: SpecialDaysStore
    @EnvironmentObject var singerStore: SingerStore
    @EnvironmentObject var player: PreviewPlayer
    @State private var editing: SpecialDay?
    @State private var showAdd = false

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                ZStack {
                    PaperBackground()
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            header
                            if specialDays.days.isEmpty {
                                emptyState
                            } else {
                                if let nearest = specialDays.sortedByCountdown.first {
                                    heroCard(nearest)
                                }
                                Text("全部日子 · 按倒计时排")
                                    .font(.system(size: 15, weight: .black, design: .rounded))
                                    .foregroundStyle(Theme.muted)
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: geo.size.width >= 700 ? 320 : 10000), spacing: 14, alignment: .top)], spacing: 14) {
                                    ForEach(specialDays.sortedByCountdown) { special in
                                        rowCard(special)
                                    }
                                }
                            }
                            widgetHint
                        }
                        .padding(.horizontal, geo.size.width >= 700 ? 28 : 20)
                        .padding(.bottom, 110)
                        .frame(maxWidth: geo.size.width >= 700 ? 980 : .infinity)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showAdd) {
                SpecialDayEditor(special: nil)
                    .environmentObject(specialDays)
            }
            .sheet(item: $editing) { special in
                SpecialDayEditor(special: special)
                    .environmentObject(specialDays)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text("纪念日")
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text("生日和纪念日，倒计时加专属歌词")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            Button {
                showAdd = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .black))
                    Text("记一个")
                        .font(.system(size: 15, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Theme.orange)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("添加生日或纪念日")
        }
        .padding(.top, 12)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "heart.fill")
                .font(.system(size: 40, weight: .black))
                .foregroundStyle(Theme.orange)
            Text("还没有记下的日子")
                .font(.system(size: 20, weight: .black, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("记下生日或纪念日，这里会倒计时，\n那天还有一句专属歌词。")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
            Button {
                showAdd = true
            } label: {
                Text("记第一个日子")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 11)
                    .background(Theme.orange)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 44)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.line, lineWidth: 1))
    }

    /// 最近的一个日子：大倒计时 + 专属歌词 + 播放
    private func heroCard(_ special: SpecialDay) -> some View {
        let info = CalendarEngine.info(for: special.next.date)
        let pick = SpecialDaysStore.lyric(for: special, info: info, singer: singerStore.singer)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: special.icon)
                    .foregroundStyle(.white)
                Text(special.title)
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer()
                TapeSticker(text: special.daysLeft == 0 ? "就是今天" : "最近的一个", rotation: 2)
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if special.daysLeft == 0 {
                    Text("就是今天")
                        .font(.system(size: 44, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                } else {
                    Text("还有")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white.opacity(0.9))
                    Text("\(special.daysLeft)")
                        .font(.system(size: 56, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Text("天")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white.opacity(0.9))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(special.dateText) · \(info.weekdayName)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                    if let ordinal = special.ordinalText {
                        Text(ordinal)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    if let elapsed = special.elapsedDays {
                        Text("第 \(elapsed) 天")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                }
            }
            Rectangle().fill(Color.white.opacity(0.35)).frame(height: 1)
            Text("「\(pick.segment)」")
                .font(.system(size: 24, weight: .black, design: .rounded))
                .foregroundStyle(.white)
            HStack(spacing: 12) {
                PlayButton(song: pick.song, size: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text("《\(pick.song.title)》· \(singerStore.singer.name)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                    Text("那天的专属歌词")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
                AppleMusicButton(song: pick.song, compact: true)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.orange)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: Theme.orange.opacity(0.35), radius: 12, y: 5)
    }

    private func rowCard(_ special: SpecialDay) -> some View {
        let info = CalendarEngine.info(for: special.next.date)
        let pick = SpecialDaysStore.lyric(for: special, info: info, singer: singerStore.singer)
        return Button {
            editing = special
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(Theme.orange.opacity(0.14))
                    Image(systemName: special.icon)
                        .font(.system(size: 18, weight: .black))
                        .foregroundStyle(Theme.orange)
                }
                .frame(width: 46, height: 46)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(special.title)
                            .font(.system(size: 16, weight: .black, design: .rounded))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                        if let ordinal = special.ordinalText {
                            Text(ordinal)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Theme.orange)
                                .clipShape(Capsule())
                        }
                    }
                    Text("\(special.dateText) · \(info.weekdayName)" + (special.elapsedDays.map { " · 第 \($0) 天" } ?? ""))
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(Theme.muted)
                    Text("「\(pick.segment)」《\(pick.song.title)》")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 1) {
                    if special.daysLeft == 0 {
                        Text("今天")
                            .font(.system(size: 20, weight: .black, design: .rounded))
                            .foregroundStyle(Theme.orange)
                    } else {
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Text("\(special.daysLeft)")
                                .font(.system(size: 26, weight: .black, design: .rounded))
                                .foregroundStyle(Theme.orange)
                            Text("天")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Theme.muted)
                        }
                    }
                    Text(special.countdownText == "就是今天" ? "专属歌词已到" : "后到来")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.muted)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.muted)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.line, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(special.title)，\(special.countdownText)，点按编辑")
    }

    private var widgetHint: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "rectangle.on.rectangle")
                .foregroundStyle(Theme.orange)
            Text("桌面和锁屏长按添加「生日 · 纪念日」小组件看倒计时。添加后长按小组件 → 编辑，填同样的名字、类型和日期；年份填了还会显示第几年。")
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(Theme.muted)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.cardSoft)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

// MARK: - 添加 / 编辑

struct SpecialDayEditor: View {
    @EnvironmentObject var specialDays: SpecialDaysStore
    @Environment(\.dismiss) private var dismiss
    let special: SpecialDay?

    @State private var name: String
    @State private var kind: String
    @State private var date: Date
    @State private var useYear: Bool
    @State private var status: String?
    @State private var confirmDelete = false

    init(special: SpecialDay?) {
        self.special = special
        _name = State(initialValue: special?.name ?? "")
        _kind = State(initialValue: special?.kind ?? "纪念日")
        let cal = CalendarEngine.gregorian
        let now = Date()
        let year = special?.year ?? cal.component(.year, from: now)
        let month = special?.month ?? cal.component(.month, from: now)
        let day = special?.day ?? cal.component(.day, from: now)
        _date = State(initialValue: cal.date(from: DateComponents(year: year, month: month, day: min(day, 28))) ?? now)
        _useYear = State(initialValue: special?.year != nil)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var preview: SpecialDay {
        let cal = CalendarEngine.gregorian
        return SpecialDay(name: trimmedName.isEmpty ? "我们" : trimmedName, kind: kind,
                          month: cal.component(.month, from: date),
                          day: cal.component(.day, from: date),
                          year: useYear ? cal.component(.year, from: date) : nil)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                PaperBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Text(special == nil ? "记一个日子" : "编辑日子")
                            .font(.system(size: 30, weight: .black, design: .rounded))
                            .foregroundStyle(Theme.ink)

                        Picker("类型", selection: $kind) {
                            Label("纪念日", systemImage: "heart.fill").tag("纪念日")
                            Label("生日", systemImage: "gift.fill").tag("生日")
                        }
                        .pickerStyle(.segmented)

                        VStack(alignment: .leading, spacing: 8) {
                            Text(kind == "生日" ? "谁的生日" : "纪念日名字")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Theme.muted)
                            TextField(kind == "生日" ? "比如：妈妈" : "比如：我们", text: $name)
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(Theme.ink)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 13)
                                .background(Theme.card)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, lineWidth: 1))
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("日期")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Theme.muted)
                            DatePicker("日期", selection: $date, displayedComponents: [.date])
                                .datePickerStyle(.graphical)
                                .tint(Theme.orange)
                                .padding(10)
                                .background(Theme.card)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
                            Toggle(kind == "生日" ? "记出生年份（显示几岁）" : "记起始年份（显示第几年）", isOn: $useYear)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Theme.ink)
                                .tint(Theme.orange)
                            Text(useYear
                                 ? "年份按上面选的日期算：\(CalendarEngine.gregorian.component(.year, from: date)) 年。"
                                 : "不记年份，只按月日每年倒计时。")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.muted)
                        }

                        // 实时预览
                        HStack(spacing: 12) {
                            Image(systemName: preview.icon)
                                .font(.system(size: 18, weight: .black))
                                .foregroundStyle(Theme.orange)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(preview.title) · \(preview.dateText)")
                                    .font(.system(size: 15, weight: .black, design: .rounded))
                                    .foregroundStyle(Theme.ink)
                                Text(preview.countdownText + (preview.ordinalText.map { " · \($0)" } ?? "")
                                     + (preview.elapsedDays.map { " · 第 \($0) 天" } ?? ""))
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(Theme.muted)
                            }
                            Spacer()
                        }
                        .padding(16)
                        .background(Theme.cardSoft)
                        .clipShape(RoundedRectangle(cornerRadius: 16))

                        if let status {
                            Text(status)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Theme.orange)
                        }

                        Button {
                            save()
                        } label: {
                            Text(special == nil ? "记下" : "保存")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Theme.orange)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(trimmedName.isEmpty)
                        .opacity(trimmedName.isEmpty ? 0.45 : 1)

                        if special != nil {
                            Button(role: .destructive) {
                                confirmDelete = true
                            } label: {
                                Text("删除这个日子")
                                    .font(.system(size: 15, weight: .bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationBarHidden(true)
            .confirmationDialog("删除这个日子？", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("删除", role: .destructive) {
                    if let special { specialDays.remove(special) }
                    dismiss()
                }
                Button("取消", role: .cancel) {}
            }
        }
        .presentationDetents([.large])
    }

    private func save() {
        let cal = CalendarEngine.gregorian
        let month = cal.component(.month, from: date)
        let day = cal.component(.day, from: date)
        let year = useYear ? cal.component(.year, from: date) : nil
        let ok: Bool
        if let special {
            ok = specialDays.update(special, name: name, kind: kind, month: month, day: day, year: year)
        } else {
            ok = specialDays.add(name: name, kind: kind, month: month, day: day, year: year)
        }
        if ok {
            dismiss()
        } else {
            status = "这个日子已经记过了，换个名字或日期。"
        }
    }
}
