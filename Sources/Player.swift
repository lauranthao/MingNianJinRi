import SwiftUI
import AVFoundation

/// 公开试听播放：iTunes Search API 的官方 30 秒试听片段（previewUrl）。
/// 严格匹配歌手 + 歌名才播；找不到就明确提示，绝不拿别的歌冒充。
/// 播放进度单独一个对象：每秒更新只重绘迷你播放条，
/// 不拖着所有观察 PreviewPlayer 的页面和播放键一起重绘（放歌卡顿的主因）
@MainActor
final class PlaybackProgress: ObservableObject {
    @Published var progress: Double = 0
    @Published var elapsed: Double = 0
    @Published var duration: Double = 0
    func reset() { progress = 0; elapsed = 0; duration = 0 }
}

@MainActor
final class PreviewPlayer: ObservableObject {
    let progressState = PlaybackProgress()
    @Published private(set) var currentSongID: String?
    @Published private(set) var currentTitle: String = ""
    @Published private(set) var currentSinger: String = ""
    @Published private(set) var isPlaying = false
    @Published private(set) var isLoading = false
    @Published var notice: String?                       // 找不到/失败的明确提示

    private var player: AVPlayer?
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var loadTask: Task<Void, Never>?
    private var statusObservation: NSKeyValueObservation?
    private var previewCache: [String: URL] = [:]
    private var trackCache: [String: URL] = [:]

    /// 歌手在曲库里的写法（繁体/英文名），用于严格匹配
    private nonisolated static let artistAliases: [Singer: [String]] = [
        .eason: ["陈奕迅", "陳奕迅", "Eason Chan"],
        .jacky: ["张学友", "張學友", "Jacky Cheung"],
        .ronald: ["郑中基", "鄭中基", "Ronald Cheng"],
        .leslie: ["张国荣", "張國榮", "Leslie Cheung"],
        .gareth: ["汤令山", "湯令山", "Gareth.T", "Gareth Tong"],
        .joker: ["薛之谦", "薛之謙", "Joker Xue"],
        .jason: ["张杰", "張杰", "Jason Zhang"],
        .dean: ["丁世光", "Dean Ting"],
        .ronghao: ["李荣浩", "李榮浩", "Li Ronghao"],
        .eric: ["周兴哲", "周興哲", "Eric Chou"],
    ]

    func isCurrent(_ song: Song) -> Bool { currentSongID == song.id }

    func toggle(_ song: Song) {
        if isCurrent(song), isLoading {
            stop()   // 加载中再点 = 取消，不重复发起搜索
            return
        }
        if isCurrent(song), player != nil {
            if isPlaying { pause() } else { resume() }
            return
        }
        play(song)
    }

    func play(_ song: Song) {
        loadTask?.cancel()
        stopInternal()
        notice = nil
        currentSongID = song.id
        currentTitle = song.title
        currentSinger = song.singer.name
        isLoading = true
        progressState.reset()
        loadTask = Task { [weak self] in
            guard let self else { return }
            do {
                let url: URL?
                if let cached = self.previewCache[song.id] {
                    url = cached
                } else {
                    url = try await Self.fetchPreviewURL(for: song)
                    if let url { self.previewCache[song.id] = url }
                }
                if Task.isCancelled { return }
                guard let url else {
                    self.isLoading = false
                    self.notice = "没找到《\(song.title)》的官方试听，这首暂时放不了。"
                    self.currentSongID = nil
                    return
                }
                self.start(url: url)
            } catch {
                if Task.isCancelled { return }
                self.isLoading = false
                self.notice = "试听加载失败，检查一下网络再试。"
                self.currentSongID = nil
            }
        }
    }

    func pause() {
        player?.pause()
        isPlaying = false
    }

    func resume() {
        guard let player else { return }
        activateSession()
        if progressState.progress >= 1 { player.seek(to: .zero); progressState.progress = 0; progressState.elapsed = 0 }
        player.play()
        isPlaying = true
    }

    func stop() {
        loadTask?.cancel()
        stopInternal()
        currentSongID = nil
        isPlaying = false
        isLoading = false
        progressState.reset()
    }

    private func stopInternal() {
        statusObservation?.invalidate()
        statusObservation = nil
        if let timeObserver, let player { player.removeTimeObserver(timeObserver) }
        timeObserver = nil
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
        endObserver = nil
        player?.pause()
        player = nil
        isPlaying = false
    }

    private var sessionReady = false
    private func activateSession() {
        guard !sessionReady else { return }
        sessionReady = true
        DispatchQueue.global(qos: .userInitiated).async {
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try? AVAudioSession.sharedInstance().setActive(true)
        }
    }

    private func start(url: URL) {
        activateSession()
        let item = AVPlayerItem(url: url)
        item.preferredForwardBufferDuration = 2
        let p = AVPlayer(playerItem: item)
        p.automaticallyWaitsToMinimizeStalling = false
        player = p
        statusObservation = item.observe(\.status, options: [.new]) { [weak self] item, _ in
            guard item.status == .failed else { return }
            Task { @MainActor in
                guard let self, self.player?.currentItem === item else { return }
                let title = self.currentTitle
                self.stop()
                self.notice = "《\(title)》试听加载失败，检查一下网络再试。"
            }
        }
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.isPlaying = false
                // 停在结尾，再点播放从头放
                self.player?.seek(to: .zero)
                self.progressState.progress = 0
                self.progressState.elapsed = 0
            }
        }
        timeObserver = p.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.5, preferredTimescale: 600), queue: .main
        ) { [weak self] time in
            Task { @MainActor in
                guard let self, let item = self.player?.currentItem else { return }
                let state = self.progressState
                let dur = item.duration.seconds
                if dur.isFinite, dur > 0, abs(state.duration - dur) > 0.1 { state.duration = dur }
                // 秒数没变就不发布，避免无谓重绘
                if Int(state.elapsed) != Int(time.seconds) { state.elapsed = time.seconds }
                if state.duration > 0 {
                    let value = min(1, time.seconds / state.duration)
                    if abs(state.progress - value) > 0.005 { state.progress = value }
                }
            }
        }
        isLoading = false
        p.play()
        isPlaying = true
    }

    // MARK: - iTunes Search（公开接口，无需账号）

    private struct SearchResponse: Decodable {
        struct Track: Decodable {
            let artistName: String?
            let trackName: String?
            let previewUrl: String?
            let trackViewUrl: String?
        }
        let results: [Track]
    }

    private nonisolated static func fetchPreviewURL(for song: Song) async throws -> URL? {
        // 港/台/大陆/美区并行查，任一区严格匹配到带试听的立刻用，
        // 不再串行等四区（慢区会把出声拖到好几秒）
        try await withThrowingTaskGroup(of: URL?.self) { group in
            for country in ["HK", "TW", "CN", "US"] {
                group.addTask {
                    let candidates = try await search(song: song, country: country)
                    return candidates.compactMap(\.preview).first
                }
            }
            for try await url in group {
                if let url {
                    group.cancelAll()
                    return url
                }
            }
            return nil
        }
    }

    /// Apple Music 完整版链接：美区优先严格匹配曲目直达；
    /// 找不到精确曲目就打开美区搜索页，不冒充。
    /// 链接换成 music:// 直达音乐 App（https 通用链接在部分
    /// 地区 / 账号下只会开网页甚至没反应）。
    func appleMusicURL(for song: Song) async -> URL {
        if let cached = trackCache[song.id] { return cached }
        for country in ["US", "HK", "TW", "CN"] {
            if Task.isCancelled { break }
            let candidates = (try? await Self.search(song: song, country: country)) ?? []
            if let link = candidates.compactMap(\.trackView).first {
                let url = Self.musicSchemeURL(from: link)
                trackCache[song.id] = url
                return url
            }
        }
        return Self.appleMusicSearchURL(for: song)
    }

    /// Apple Music 搜索页（music:// 直达音乐 App），点按立刻能跳
    nonisolated static func appleMusicSearchURL(for song: Song) -> URL {
        var comps = URLComponents(string: "music://music.apple.com/us/search")!
        comps.queryItems = [URLQueryItem(name: "term", value: "\(song.singer.name) \(song.title)")]
        return comps.url ?? URL(string: "music://music.apple.com/us")!
    }

    /// https 搜索页兜底（music:// 打不开时用）
    nonisolated static func appleMusicWebSearchURL(for song: Song) -> URL {
        var comps = URLComponents(string: "https://music.apple.com/us/search")!
        comps.queryItems = [URLQueryItem(name: "term", value: "\(song.singer.name) \(song.title)")]
        return comps.url ?? URL(string: "https://music.apple.com/us")!
    }

    private nonisolated static func musicSchemeURL(from url: URL) -> URL {
        guard var comps = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return url }
        comps.scheme = "music"
        return comps.url ?? url
    }

    /// 返回按匹配质量排序的候选：完整歌名全对 > 去括号后缀全对，
    /// 歌手全对 > 歌手包含别名（合作曲）。歌名不对一律不用。
    private nonisolated static func search(song: Song, country: String) async throws -> [(preview: URL?, trackView: URL?)] {
        var comps = URLComponents(string: "https://itunes.apple.com/search")!
        comps.queryItems = [
            URLQueryItem(name: "term", value: "\(song.singer.name) \(song.title)"),
            URLQueryItem(name: "media", value: "music"),
            URLQueryItem(name: "entity", value: "song"),
            URLQueryItem(name: "limit", value: "25"),
            URLQueryItem(name: "country", value: country),
        ]
        guard let url = comps.url else { return [] }
        var request = URLRequest(url: url)
        request.timeoutInterval = 8
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { return [] }
        let decoded = try JSONDecoder().decode(SearchResponse.self, from: data)
        let aliases = (artistAliases[song.singer] ?? [song.singer.name]).map { normalize($0) }
        let wantFull = normalize(song.title, stripSuffix: false)
        let wantStripped = normalize(song.title)
        var ranked: [(score: Int, preview: URL?, trackView: URL?)] = []
        for track in decoded.results {
            guard let artist = track.artistName, let title = track.trackName else { continue }
            let full = normalize(title, stripSuffix: false)
            let stripped = normalize(title)
            let titleScore: Int
            if full == wantFull { titleScore = 2 }
            else if stripped == wantStripped { titleScore = 1 }
            else { continue }
            let previewURL = track.previewUrl.flatMap { URL(string: $0) }
            let trackViewURL = track.trackViewUrl.flatMap { URL(string: $0) }
            guard previewURL != nil || trackViewURL != nil else { continue }
            let artistNorm = normalize(artist)
            let artistScore: Int
            if aliases.contains(artistNorm) { artistScore = 2 }
            else if aliases.contains(where: { artistNorm.contains($0) }) { artistScore = 1 }
            else { continue }
            ranked.append((titleScore * 10 + artistScore, previewURL, trackViewURL))
        }
        return ranked.sorted { $0.score > $1.score }.map { ($0.preview, $0.trackView) }
    }

    /// 繁→简、去括号后缀（Live/电影版等）、去标点空格、小写
    private nonisolated static func normalize(_ raw: String, stripSuffix: Bool = true) -> String {
        var s = raw
        if let converted = s.applyingTransform(StringTransform(rawValue: "Hant-Hans"), reverse: false) {
            s = converted
        }
        if stripSuffix {
            for sep in ["(", "（", "[", "【"] {
                if let range = s.range(of: sep) { s = String(s[..<range.lowerBound]) }
            }
        }
        let stripped = s.unicodeScalars.filter {
            CharacterSet.alphanumerics.contains($0)
        }
        return String(String.UnicodeScalarView(stripped)).lowercased()
    }
}

/// 圆形播放键：点歌播放 / 暂停，加载中转圈
struct PlayButton: View {
    @EnvironmentObject var player: PreviewPlayer
    let song: Song
    var size: CGFloat = 44
    var body: some View {
        let isCurrent = player.isCurrent(song)
        Button {
            player.toggle(song)
        } label: {
            ZStack {
                Circle().fill(isCurrent ? Theme.ink : Theme.orange)
                if isCurrent, player.isLoading {
                    ProgressView().tint(.white).scaleEffect(0.85)
                } else {
                    Image(systemName: (isCurrent && player.isPlaying) ? "pause.fill" : "play.fill")
                        .font(.system(size: size * 0.42, weight: .black))
                        .foregroundStyle(isCurrent ? Theme.onInk : .white)
                        .offset(x: (isCurrent && player.isPlaying) ? 0 : size * 0.04)
                }
            }
            .frame(width: size, height: size)
            .shadow(color: Theme.orange.opacity(0.35), radius: 6, y: 3)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isCurrent && player.isPlaying ? "暂停《\(song.title)》" : "播放《\(song.title)》30秒试听")
    }
}

/// 底部迷你播放条：歌名、进度、暂停/关闭；明确标注 30 秒试听
struct MiniPlayerBar: View {
    @EnvironmentObject var player: PreviewPlayer
    var body: some View {
        if player.currentSongID != nil {
            MiniPlayerContent(progressState: player.progressState)
        }
    }
}

private struct MiniPlayerContent: View {
    @EnvironmentObject var player: PreviewPlayer
    @ObservedObject var progressState: PlaybackProgress
    var body: some View {
        Group {
            VStack(spacing: 8) {
                HStack(spacing: 12) {
                    Button {
                        if player.isLoading { player.stop() }
                        else if player.isPlaying { player.pause() } else { player.resume() }
                    } label: {
                        ZStack {
                            Circle().fill(Theme.orange)
                            if player.isLoading {
                                ProgressView().tint(.white).scaleEffect(0.8)
                            } else {
                                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                    .font(.system(size: 16, weight: .black))
                                    .foregroundStyle(.white)
                            }
                        }
                        .frame(width: 40, height: 40)
                    }
                    .buttonStyle(.plain)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("《\(player.currentTitle)》· \(player.currentSinger)")
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                        Text(player.isLoading ? "正在找官方试听…" : "官方 30 秒试听 · \(timeText(progressState.elapsed)) / \(timeText(progressState.duration))")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Button { player.stop() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(Theme.muted)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("停止播放")
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.line)
                        Capsule().fill(Theme.orange)
                            .frame(width: max(4, geo.size.width * progressState.progress))
                    }
                }
                .frame(height: 4)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.line, lineWidth: 1))
            .shadow(color: .black.opacity(0.14), radius: 14, y: 6)
            .padding(.horizontal, 14)
            .padding(.bottom, 6)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    private func timeText(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded()))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
