import SwiftUI

struct DayDetailView: View {
    @EnvironmentObject var favorites: FavoritesStore
    @EnvironmentObject var player: PreviewPlayer
    @EnvironmentObject var specialDays: SpecialDaysStore
    let info: DayInfo
    var singer: Singer = .eason
    @Environment(\.dismiss) var dismiss
    @State private var revealed = false
    @State private var segmentIndex = 0
    @State private var flipped = false
    @State private var showSongDetail = false

    var body: some View {
        let pick = LyricPicker.pick(for: info, singer: singer)
        let segments = pick.song.segments
        let shown = segments.isEmpty ? pick.song.title : segments[abs(segmentIndex) % segments.count]
        ZStack {
            PaperBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        TapeSticker(text: pick.reason, rotation: -2)
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(Theme.muted)
                        }
                        .buttonStyle(.plain)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(info.year)年\(info.month)月\(info.day)日")
                            .font(.system(size: 34, weight: .black, design: .rounded))
                        Text("\(info.weekdayName) · 农历\(info.lunarText)" + (info.occasionText.map { " · \($0)" } ?? ""))
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Theme.muted)
                    }
                    .foregroundStyle(Theme.ink)

                    ForEach(specialDays.matching(year: info.year, month: info.month, day: info.day)) { special in
                        SpecialDayBanner(special: special, info: info, singer: singer)
                    }

                    // 拆歌词：逐字散开再拼回
                    VStack(alignment: .leading, spacing: 12) {
                        Text("拆开这一句")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Theme.orange)
                        SplitLyricView(text: shown, revealed: revealed)
                        Button {
                            withAnimation(.spring(response: 0.55, dampingFraction: 0.75)) { revealed.toggle() }
                        } label: {
                            Text(revealed ? "拼回去" : "拆开它")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Theme.onInk)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 9)
                                .background(Theme.ink)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.line, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])))

                    // 点歌名卡片翻同歌多段
                    Button {
                        guard !segments.isEmpty else { return }
                        withAnimation(.easeInOut(duration: 0.45)) {
                            flipped.toggle()
                            segmentIndex = (segmentIndex + 1) % segments.count
                            revealed = false
                        }
                    } label: {
                        HStack(spacing: 14) {
                            DoodleCover(title: pick.song.album, year: pick.song.year, seedSalt: pick.song.singer.rawValue, singerName: pick.song.singer.name)
                                .frame(width: 74, height: 74)
                            VStack(alignment: .leading, spacing: 5) {
                                Text("《\(pick.song.title)》")
                                    .font(.system(size: 22, weight: .black, design: .rounded))
                                    .foregroundStyle(Theme.ink)
                                Text("点卡片翻下一段 · \(segments.isEmpty ? 0 : segmentIndex % segments.count + 1)/\(segments.count)")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(Theme.muted)
                                Text("作词 \(pick.song.lyricist) · 《\(pick.song.album)》\(pick.song.year)")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .foregroundStyle(Theme.orange)
                        }
                        .padding(16)
                        .background(Theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.line, lineWidth: 1))
                        .rotation3DEffect(.degrees(flipped ? 360 : 0), axis: (x: 0, y: 1, z: 0))
                    }
                    .buttonStyle(.plain)

                    HStack(spacing: 14) {
                        PlayButton(song: pick.song, size: 48)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("放这一首")
                                .font(.system(size: 16, weight: .black, design: .rounded))
                                .foregroundStyle(Theme.ink)
                            Text("官方 30 秒试听")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        AppleMusicButton(song: pick.song)
                    }
                    HStack(spacing: 14) {
                        HeartButton(songID: pick.song.id, size: 24)
                        Text("收藏这一首")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Theme.ink)
                        Spacer()
                        Button { showSongDetail = true } label: {
                            Text("歌曲详情 →")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Theme.orange)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
                .padding(22)
            }
        }
        .sheet(isPresented: $showSongDetail) {
            SongDetailView(song: pick.song)
                .environmentObject(favorites)
                .environmentObject(player)
        }
        .onAppear {
            segmentIndex = pick.song.segments.firstIndex(of: pick.segment) ?? 0
        }
    }
}

struct SplitLyricView: View {
    let text: String
    let revealed: Bool
    var body: some View {
        let chars = Array(text)
        // 字格随容器宽度自适应：手机约 6 列，大屏格子更大不拉伸
        let columns = [GridItem(.adaptive(minimum: 54, maximum: 76), spacing: 8)]
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(Array(chars.enumerated()), id: \.offset) { idx, ch in
                Text(String(ch))
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .foregroundStyle(idx % 5 == 2 ? Theme.orange : Theme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
                    .rotationEffect(.degrees(revealed ? Double((idx * 37) % 17) - 8 : 0))
                    .offset(y: revealed ? CGFloat((idx * 23) % 13) - 6 : 0)
                    .animation(.spring(response: 0.5, dampingFraction: 0.7).delay(Double(idx) * 0.045), value: revealed)
            }
        }
    }
}

struct SongDetailView: View {
    let song: Song
    @Environment(\.dismiss) var dismiss
    var body: some View {
        ZStack {
            PaperBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(Theme.muted)
                        }
                        .buttonStyle(.plain)
                    }
                    DoodleCover(title: song.album, year: song.year, seedSalt: song.singer.rawValue, singerName: song.singer.name)
                        .frame(maxWidth: 280)
                        .frame(maxWidth: .infinity)
                    HStack(alignment: .center) {
                        Text("《\(song.title)》")
                            .font(.system(size: 34, weight: .black, design: .rounded))
                            .foregroundStyle(Theme.ink)
                        Spacer()
                        HeartButton(songID: song.id, size: 26)
                    }
                    HStack(spacing: 14) {
                        PlayButton(song: song, size: 54)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("播放试听")
                                .font(.system(size: 17, weight: .black, design: .rounded))
                                .foregroundStyle(Theme.ink)
                            Text("官方 30 秒试听 · 找不到会明确提示")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Theme.muted)
                        }
                        Spacer()
                    }
                    AppleMusicButton(song: song)
                    VStack(alignment: .leading, spacing: 10) {
                        detailRow("作词", song.lyricist)
                        detailRow("出处专辑", "《\(song.album)》")
                        detailRow("发行年份", "\(song.year)")
                        detailRow("演唱", song.singer.name)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line, lineWidth: 1))

                    Text("精选短句")
                        .font(.system(size: 17, weight: .black, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    ForEach(Array(song.segments.enumerated()), id: \.offset) { idx, seg in
                        HStack(spacing: 12) {
                            Text("\(idx + 1)")
                                .font(.system(size: 14, weight: .black, design: .monospaced))
                                .foregroundStyle(.white)
                                .frame(width: 26, height: 26)
                                .background(Theme.orange)
                                .clipShape(Circle())
                            Text("「\(seg)」")
                                .font(.system(size: 19, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.ink)
                            Spacer()
                        }
                        .padding(.vertical, 4)
                    }
                    Text("歌词为短句精选，每句不超过一句；封面为原创涂鸦，不使用原专辑图。")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
                .padding(22)
            }
        }
    }

    private func detailRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Theme.muted)
                .frame(width: 86, alignment: .leading)
            Text(value)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Theme.ink)
            Spacer()
        }
    }
}
