import Foundation

/// App 与小组件共享的歌手选择。
///
/// App 在设置里选歌手后写进 App Group 共享容器，小组件读同一份，
/// 所以桌面 / 锁屏小组件跟随设置里的歌手变化，不再固定陈奕迅。
///
/// 自签工具可能改写 Bundle ID 并给 App Group 名加后缀
/// （例如 AltStore 把团队 ID 拼到后面），所以组名不写死：
/// 运行时按当前 Bundle ID 推导候选组名，写入时全部候选都写，
/// 读取时取时间戳最新的一份。没被授权的组写入会静默失败，
/// 不影响 App 本身；真正共享的那一份小组件能读到。
enum SharedSingerSelection {
    static let key = "selectedSinger"
    static let stampKey = "selectedSingerUpdatedAt"
    /// 工程 entitlements 里声明的组名
    static let declaredGroup = "group.com.haostudio.mingnianjinri"

    /// 候选共享组名：声明组名 + 按运行时 Bundle ID 推导的组名。
    static var suiteNames: [String] {
        var names: [String] = []
        func add(_ name: String) {
            if !name.isEmpty && !names.contains(name) { names.append(name) }
        }
        add(declaredGroup)
        if let bundleID = Bundle.main.bundleIdentifier {
            // 小组件的 Bundle ID 带 widget 段（改写后可能不在末尾），去掉它
            // 与主 App 推导到同一个组名。
            let base = bundleID
                .split(separator: ".")
                .filter { $0 != "widget" }
                .joined(separator: ".")
            add("group.\(base)")
            // Bundle ID 被拼了后缀时，再试去掉最后一段的组名
            let parts = base.split(separator: ".")
            if parts.count > 3 {
                add("group." + parts.dropLast().joined(separator: "."))
            }
        }
        return names
    }

    /// 保存选择：本机一份 + 每个候选共享组一份，带时间戳。
    static func save(_ singer: Singer) {
        let stamp = Date().timeIntervalSince1970
        UserDefaults.standard.set(singer.rawValue, forKey: key)
        UserDefaults.standard.set(stamp, forKey: stampKey)
        for name in suiteNames {
            guard let defaults = UserDefaults(suiteName: name) else { continue }
            defaults.set(singer.rawValue, forKey: key)
            defaults.set(stamp, forKey: stampKey)
        }
    }

    /// 读取选择：共享组与本机里取时间戳最新的一份，都没有就默认陈奕迅。
    static func load() -> Singer {
        var best: (singer: Singer, stamp: Double)?
        func consider(_ defaults: UserDefaults?) {
            guard let defaults,
                  let raw = defaults.string(forKey: key),
                  let singer = Singer(rawValue: raw) else { return }
            let stamp = defaults.double(forKey: stampKey)
            if best == nil || stamp > best!.stamp {
                best = (singer, stamp)
            }
        }
        for name in suiteNames {
            consider(UserDefaults(suiteName: name))
        }
        consider(.standard)
        return best?.singer ?? .eason
    }
}
