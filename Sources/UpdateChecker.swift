import SwiftUI

struct AppUpdate: Identifiable, Equatable {
    var id: String { tag }
    let tag: String
    let title: String
    let notes: String
    let downloadURL: URL
}

/// 在线更新：查 GitHub Release 最新版。
/// 启动自动检测可关闭（设置里开关）；手动检查永远可用。
@MainActor
final class UpdateChecker: ObservableObject {
    @Published var autoCheck: Bool {
        didSet { UserDefaults.standard.set(autoCheck, forKey: "autoCheckUpdate") }
    }
    @Published var checking = false
    @Published var available: AppUpdate?
    @Published var statusText: String?

    private var skippedTag: String? {
        get { UserDefaults.standard.string(forKey: "skippedUpdateTag") }
        set { UserDefaults.standard.set(newValue, forKey: "skippedUpdateTag") }
    }

    init() {
        if UserDefaults.standard.object(forKey: "autoCheckUpdate") == nil {
            autoCheck = true
        } else {
            autoCheck = UserDefaults.standard.bool(forKey: "autoCheckUpdate")
        }
    }

    var currentVersionText: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        return "\(v) (build \(b))"
    }

    func checkOnLaunch() async {
        guard autoCheck else { return }
        await check(manual: false)
    }

    func checkManually() async {
        await check(manual: true)
    }

    func skipCurrent() {
        if let tag = available?.tag { skippedTag = tag }
        available = nil
    }

    private func check(manual: Bool) async {
        guard !checking else { return }
        checking = true
        if manual { statusText = "正在检查…" }
        defer { checking = false }
        guard let url = URL(string: "https://api.github.com/repos/lauranthao/MingNianJinRi/releases/latest") else { return }
        var req = URLRequest(url: url)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        req.timeoutInterval = 15
        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                if manual {
                    statusText = (response as? HTTPURLResponse)?.statusCode == 404
                        ? "还没有发布版本"
                        : "暂时查不到，稍后再试"
                }
                return
            }
            let release = try JSONDecoder().decode(GitHubRelease.self, from: data)
            guard Self.isNewer(tag: release.tagName) else {
                if manual { statusText = "已是最新版本 \(currentVersionText)" }
                return
            }
            if !manual && release.tagName == skippedTag { return }
            let ipa = release.assets.first { $0.name.lowercased().hasSuffix(".ipa") }
            guard let link = URL(string: ipa?.browserDownloadURL ?? release.htmlURL) else { return }
            available = AppUpdate(
                tag: release.tagName,
                title: release.name ?? release.tagName,
                notes: String((release.body ?? "").prefix(600)),
                downloadURL: link
            )
            if manual { statusText = "发现新版本 \(release.tagName)" }
        } catch {
            if manual { statusText = "检查失败，看看网络再试" }
        }
    }

    /// tag 形如 v0.1.0-build11：先比语义版本，再比 build 号，
    /// 避免以后升到 0.2.0 但 build 号较小时漏报。
    static func isNewer(tag: String) -> Bool {
        let currentBuild = Int(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "") ?? 0
        let current = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0")
            .split(separator: ".").map { Int($0) ?? 0 }
        let versionPart = tag.split(separator: "-").first.map(String.init) ?? tag
        let remote = versionPart.filter { $0.isNumber || $0 == "." }
            .split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(current.count, remote.count) {
            let c = i < current.count ? current[i] : 0
            let r = i < remote.count ? remote[i] : 0
            if r != c { return r > c }
        }
        if let range = tag.range(of: #"build(\d+)"#, options: .regularExpression) {
            let digits = tag[range].filter(\.isNumber)
            if let remoteBuild = Int(digits) { return remoteBuild > currentBuild }
        }
        return false
    }

    private struct GitHubRelease: Decodable {
        let tagName: String
        let name: String?
        let body: String?
        let htmlURL: String
        let assets: [Asset]
        struct Asset: Decodable {
            let name: String
            let browserDownloadURL: String
            enum CodingKeys: String, CodingKey {
                case name
                case browserDownloadURL = "browser_download_url"
            }
        }
        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
            case name, body, assets
            case htmlURL = "html_url"
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var updater: UpdateChecker
    @EnvironmentObject var specialDays: SpecialDaysStore
    @AppStorage("appearanceMode") private var appearanceMode = AppearanceMode.system.rawValue
    @State private var newName = ""
    @State private var newKind = "生日"
    @State private var newDate = Date()
    @State private var specialStatus: String?
    var body: some View {
        NavigationStack {
            GeometryReader { geo in
            ZStack {
                PaperBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Text("设置")
                            .font(.system(size: 40, weight: .black, design: .rounded))
                            .foregroundStyle(Theme.ink)
                            .padding(.top, 12)

                        // 大屏设置卡片双列，手机单列
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: min(360, max(260, geo.size.width - 40))), spacing: 18, alignment: .top)], spacing: 18) {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("在线更新")
                                .font(.system(size: 18, weight: .black, design: .rounded))
                                .foregroundStyle(Theme.ink)
                            Toggle("启动时检测新版本", isOn: $updater.autoCheck)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(Theme.ink)
                                .tint(Theme.orange)
                            Text("关掉后打开 App 不再自动检测，手动检查不受影响。")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.muted)
                            HStack(spacing: 12) {
                                Button {
                                    Task { await updater.checkManually() }
                                } label: {
                                    HStack(spacing: 8) {
                                        if updater.checking {
                                            ProgressView().tint(.white)
                                        }
                                        Text(updater.checking ? "检查中…" : "检查更新")
                                            .font(.system(size: 15, weight: .bold))
                                    }
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 18)
                                    .padding(.vertical, 10)
                                    .background(Theme.orange)
                                    .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                                .disabled(updater.checking)
                                if let status = updater.statusText {
                                    Text(status)
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(Theme.muted)
                                }
                            }
                            Text("当前版本 \(updater.currentVersionText)")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Theme.muted)
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line, lineWidth: 1))

                        // 外观：深色模式
                        VStack(alignment: .leading, spacing: 14) {
                            Text("外观")
                                .font(.system(size: 18, weight: .black, design: .rounded))
                                .foregroundStyle(Theme.ink)
                            Picker("外观", selection: $appearanceMode) {
                                ForEach(AppearanceMode.allCases) { mode in
                                    Text(mode.label).tag(mode.rawValue)
                                }
                            }
                            .pickerStyle(.segmented)
                            Text("深色是暖炭纸面，封面保持米白。")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.muted)
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line, lineWidth: 1))

                        // 生日 / 纪念日专属歌词
                        VStack(alignment: .leading, spacing: 14) {
                            Text("生日 · 纪念日")
                                .font(.system(size: 18, weight: .black, design: .rounded))
                                .foregroundStyle(Theme.ink)
                            Text("记下重要的日子，那天打开 App，会有一句专属歌词。只存在本机。桌面和锁屏还能加「生日 · 纪念日」小组件看倒计时，添加后长按小组件编辑，填同样的名字和日期。")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.muted)
                            ForEach(specialDays.days) { special in
                                HStack(spacing: 10) {
                                    Image(systemName: special.kind == "生日" ? "gift.fill" : "heart.fill")
                                        .foregroundStyle(Theme.orange)
                                    Text("\(special.name) · \(special.kind)")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(Theme.ink)
                                    Spacer()
                                    Text(special.dateText)
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(Theme.muted)
                                    Button {
                                        specialDays.remove(special)
                                    } label: {
                                        Image(systemName: "trash")
                                            .foregroundStyle(Theme.muted)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("删除\(special.name)的\(special.kind)")
                                }
                            }
                            TextField("名字，比如：妈妈 / 我们", text: $newName)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(Theme.ink)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(Theme.cardSoft)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
                            HStack(spacing: 12) {
                                Picker("类型", selection: $newKind) {
                                    Text("生日").tag("生日")
                                    Text("纪念日").tag("纪念日")
                                }
                                .pickerStyle(.segmented)
                                .frame(width: 150)
                                DatePicker("日期", selection: $newDate, displayedComponents: [.date])
                                    .labelsHidden()
                                    .tint(Theme.orange)
                                Spacer()
                                Button {
                                    let cal = CalendarEngine.gregorian
                                    let added = specialDays.add(
                                        name: newName,
                                        kind: newKind,
                                        month: cal.component(.month, from: newDate),
                                        day: cal.component(.day, from: newDate)
                                    )
                                    specialStatus = added ? "记下了" : "这个日子已经记过了"
                                    if added { newName = "" }
                                } label: {
                                    Text("记下")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 18)
                                        .padding(.vertical, 9)
                                        .background(Theme.orange)
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                                .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                                .opacity(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
                            }
                            if let specialStatus {
                                Text(specialStatus)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Theme.muted)
                            }
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line, lineWidth: 1))

                        }
                        Text("明年今日，又再要记起。")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.muted)
                    }
                    .padding(.horizontal, geo.size.width >= 700 ? 28 : 20)
                    .padding(.bottom, 28)
                }
            }
            }
            .navigationBarHidden(true)
        }
    }
}
