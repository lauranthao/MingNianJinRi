import Foundation

/// App 与小组件共享的生日 / 纪念日数据。
///
/// 以前纪念日只存 App 本机 UserDefaults，小组件根本读不到，
/// 只能长按小组件再手填一遍。现在 App 每次增删改都把整份列表
/// 写进 App Group 共享容器并刷新小组件；小组件没手填时自动读
/// App 里最近到来的一个。长按手填的名字仍然优先，可覆盖自动读取。
///
/// 组名推导与歌手选择共用 SharedSingerSelection.suiteNames：
/// 自签改写 Bundle ID 时 App 与小组件仍推导到同一组。
/// 共享容器被自签剥掉时写入静默失败，小组件退回手填，不空白。
enum SharedSpecialDays {
    static let key = "sharedSpecialDays"
    static let stampKey = "sharedSpecialDaysUpdatedAt"

    struct Record: Codable, Equatable {
        var name: String
        var kind: String          // "生日" 或 "纪念日"
        var month: Int
        var day: Int
        var year: Int?
    }

    /// 保存整份列表：本机一份 + 每个候选共享组一份，带时间戳。
    static func save(_ records: [Record]) {
        guard let data = try? JSONEncoder().encode(records) else { return }
        let stamp = Date().timeIntervalSince1970
        UserDefaults.standard.set(data, forKey: key)
        UserDefaults.standard.set(stamp, forKey: stampKey)
        for name in SharedSingerSelection.suiteNames {
            guard let defaults = UserDefaults(suiteName: name) else { continue }
            defaults.set(data, forKey: key)
            defaults.set(stamp, forKey: stampKey)
        }
    }

    /// 读取列表：共享组与本机里取时间戳最新的一份。
    /// 小组件的本机 defaults 是它自己的，读不到 App 的，
    /// 所以真正生效的是共享组那份；App 侧则能读回自己写的。
    static func load() -> [Record] {
        var best: (records: [Record], stamp: Double)?
        func consider(_ defaults: UserDefaults?) {
            guard let defaults,
                  let data = defaults.data(forKey: key),
                  let records = try? JSONDecoder().decode([Record].self, from: data)
            else { return }
            let stamp = defaults.double(forKey: stampKey)
            if best == nil || stamp > best!.stamp {
                best = (records, stamp)
            }
        }
        for name in SharedSingerSelection.suiteNames {
            consider(UserDefaults(suiteName: name))
        }
        consider(.standard)
        return best?.records ?? []
    }

    /// 离某天最近到来的一个（今天的排最前），小组件自动显示它。
    static func nearest(from date: Date) -> Record? {
        load().min {
            let a = SpecialDayCore.nextOccurrence(month: $0.month, day: $0.day, from: date).daysLeft
            let b = SpecialDayCore.nextOccurrence(month: $1.month, day: $1.day, from: date).daysLeft
            return (a, $0.month, $0.day) < (b, $1.month, $1.day)
        }
    }
}
