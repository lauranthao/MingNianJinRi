import Foundation

enum Singer: String, CaseIterable, Identifiable, Hashable {
    case eason, jacky, ronald, leslie, gareth, joker, jason, dean, ronghao, eric
    var id: String { rawValue }
    var name: String {
        switch self {
        case .eason: return "陈奕迅"
        case .jacky: return "张学友"
        case .ronald: return "郑中基"
        case .leslie: return "张国荣"
        case .gareth: return "汤令山"
        case .joker: return "薛之谦"
        case .jason: return "张杰"
        case .dean: return "丁世光"
        case .ronghao: return "李荣浩"
        case .eric: return "周兴哲"
        }
    }
    var tagline: String {
        switch self {
        case .eason: return "每日一句 · 陈奕迅歌词日历"
        case .jacky: return "每日一句 · 张学友歌词日历"
        case .ronald: return "每日一句 · 郑中基歌词日历"
        case .leslie: return "每日一句 · 张国荣歌词日历"
        case .gareth: return "每日一句 · 汤令山 Gareth.T 歌词日历"
        case .joker: return "每日一句 · 薛之谦歌词日历"
        case .jason: return "每日一句 · 张杰歌词日历"
        case .dean: return "每日一句 · 丁世光歌词日历"
        case .ronghao: return "每日一句 · 李荣浩歌词日历"
        case .eric: return "每日一句 · 周兴哲歌词日历"
        }
    }
}

struct Song: Identifiable, Hashable {
    let id: String
    var singer: Singer = .eason
    let title: String
    let lyricist: String
    let album: String
    let year: Int
    let segments: [String]
    let tags: [String]
}

enum SongData {
    static let easonSongs: [Song] = [
        Song(id: "mingnian", title: "明年今日", lyricist: "林夕", album: "The Line-Up", year: 2002,
             segments: ["明年今日别要再失眠", "床褥都改变", "如果有幸会面", "或在同伴新婚的盛宴"],
             tags: ["除夕", "跨年", "跨年夜", "新年"]),
        Song(id: "shinian", title: "十年", lyricist: "林夕", album: "黑白灰", year: 2003,
             segments: ["十年之前我不认识你", "你不属于我", "我们还是一样", "陪在一个陌生人左右"],
             tags: ["回忆"]),
        Song(id: "fujisan", title: "富士山下", lyricist: "林夕", album: "What's Going On...?", year: 2006,
             segments: ["谁能凭爱意要富士山私有", "何不把悲哀感觉", "假设是来日或你", "记得要共最美的人"],
             tags: ["冬天", "雪"]),
        Song(id: "aiqingzhuanyi", title: "爱情转移", lyricist: "林夕", album: "认了吧", year: 2007,
             segments: ["徘徊过多少橱窗", "住过多少旅馆", "才会觉得分离", "并不是冤枉"],
             tags: ["情人节"]),
        Song(id: "kge", title: "K歌之王", lyricist: "林夕", album: "打得火热", year: 2000,
             segments: ["我以为要是唱得用心良苦", "你总会对我多点在乎", "我已经相信", "有些人我永远不必等"],
             tags: ["夜晚"]),
        Song(id: "danche", title: "单车", lyricist: "黄伟文", album: "Shall We Dance? Shall We Talk!", year: 2001,
             segments: ["不要不要假设我知道", "一切一切也都是为我而做", "为何这么伟大", "如此感觉不到"],
             tags: ["父亲节", "感恩"]),
        Song(id: "tuofeilun", title: "陀飞轮", lyricist: "黄伟文", album: "Time Flies", year: 2010,
             segments: ["过去十八岁没戴表", "不过有时间", "够我没有后顾野性贪玩", "用我尚有换我没有"],
             tags: ["生日", "时间"]),
        Song(id: "fukua", title: "浮夸", lyricist: "黄伟文", album: "U87", year: 2005,
             segments: ["有人问我我就会讲", "但是无人来", "我期待到无奈", "有话要讲得不到装载"],
             tags: ["夜晚"]),
        Song(id: "kugua", title: "苦瓜", lyricist: "黄伟文", album: "Time Flies", year: 2010,
             segments: ["共你干一杯再练一练胆", "其实人生并非虚耗", "青春的快餐只要求快", "不理哪一家哪一晚"],
             tags: ["重阳", "夏天"]),
        Song(id: "sunyou", title: "最佳损友", lyricist: "黄伟文", album: "Life Continues...", year: 2006,
             segments: ["朋友我当你一世朋友", "奇怪过去再不堪回首", "怀缅时时其实还有", "从来未顺利遇上好景降临"],
             tags: ["朋友"]),
        Song(id: "yisibugua", title: "一丝不挂", lyricist: "林夕", album: "Time Flies", year: 2010,
             segments: ["但凡未得到", "但凡是过去", "总是最登对", "难道爱本身可爱在于束缚"],
             tags: ["回忆"]),
        Song(id: "renwoxing", title: "任我行", lyricist: "林夕", album: "The Key", year: 2013,
             segments: ["天真得只有你", "令神仙鱼归天要怪谁", "世上有多少个缤纷乐园", "任你行"],
             tags: ["儿童节", "春天"]),
        Song(id: "shalong", title: "沙龙", lyricist: "黄伟文", album: "H3M", year: 2009,
             segments: ["留住温度速度温柔和愤怒", "凝住今日怎样好", "捉紧生命浓度", "坦白流露感情和态度"],
             tags: ["清明", "照片"]),
        Song(id: "qibainian", title: "七百年后", lyricist: "林夕", album: "H3M", year: 2009,
             segments: ["文明能压碎", "情怀不衰", "无论枯干山水", "旧时年月投入垃圾里"],
             tags: ["时间"]),
        Song(id: "renlai", title: "人来人往", lyricist: "林夕", album: "The Line-Up", year: 2002,
             segments: ["闭起双眼你最挂念谁", "眼睛睁开身边竟是谁", "感激车站里", "尚有月台能让我们满足到落泪"],
             tags: ["离别"]),
        Song(id: "dakaiyanjie", title: "大开眼戒", lyricist: "林夕", album: "The Line-Up", year: 2002,
             segments: ["若你喜欢怪人", "其实我很美", "何不心照", "总会有一天"],
             tags: ["自信"]),
        Song(id: "shallwetalk", title: "Shall We Talk", lyricist: "林夕", album: "Shall We Dance? Shall We Talk!", year: 2001,
             segments: ["陪我讲", "陪我讲出我们最后何以生疏", "谁怕讲", "谁会可悲得过孤独探戈"],
             tags: ["夜晚"]),
        Song(id: "wurenzhijing", title: "无人之境", lyricist: "林夕", album: "The Easy Ride", year: 2001,
             segments: ["这个世界最坏罪名", "叫太易动情", "但我喜欢这罪名", "无人之境"],
             tags: ["夜晚"]),
        Song(id: "diqiuwuhua", title: "当这地球没有花", lyricist: "林夕", album: "The Easy Ride", year: 2001,
             segments: ["当赤道留住雪花", "眼泪融掉细沙", "你肯珍惜我吗", "当这地球没有花"],
             tags: ["冬天", "雪"]),
        Song(id: "fangbushengfang", title: "防不胜防", lyricist: "黄伟文", album: "打得火热", year: 2000,
             segments: ["越渴望见面然后发现", "中间隔着那十年", "我最爱的人", "你却像一张旧照片"],
             tags: ["回忆"]),
        Song(id: "dahuiyuanxing", title: "打回原形", lyricist: "黄伟文", album: "打得火热", year: 2000,
             segments: ["情人游天地日月换行李", "如果失忆我渴望再多一次", "认识你", "与你说些无聊事"],
             tags: ["旅行"]),
        Song(id: "mianmian", title: "绵绵", lyricist: "林夕", album: "打得火热", year: 2000,
             segments: ["从来未爱你", "绵绵", "可惜我爱怀念", "尤其是代我伤心的唱片"],
             tags: ["端午", "雨"]),
        Song(id: "shiyihudie", title: "失忆蝴蝶", lyricist: "黄伟文", album: "...3mm", year: 2012,
             segments: ["还没化灰已经发出光", "末路风光", "我也学你将一切都放下", "给你自由"],
             tags: ["春天"]),
        Song(id: "suiyueruge", title: "岁月如歌", lyricist: "刘卓辉", album: "Live For Today", year: 2003,
             segments: ["爱上了看见你", "如何不懂谦卑", "去讲心中理想", "不会俗气"],
             tags: ["新年", "时间"]),
        Song(id: "haojiubujian", title: "好久不见", lyricist: "施立", album: "认了吧", year: 2007,
             segments: ["我来到你的城市", "走过你来时的路", "想象着没我的日子", "你是怎样的孤独"],
             tags: ["城市"]),
        Song(id: "taotai", title: "淘汰", lyricist: "周杰伦", album: "认了吧", year: 2007,
             segments: ["只能说我输了", "也许是你怕了", "我们的回忆没有皱褶", "你却用离开烫下句点"],
             tags: ["离别"]),
        Song(id: "hongmeigui", title: "红玫瑰", lyricist: "李焯雄", album: "认了吧", year: 2007,
             segments: ["梦里梦到醒不来的梦", "红线里被软禁的红", "所有刺激剩下疲乏的痛", "再无动于衷"],
             tags: ["七夕"]),
        Song(id: "baimeigui", title: "白玫瑰", lyricist: "李焯雄", album: "What's Going On...?", year: 2006,
             segments: ["白如白牙热情被吞噬", "香槟早挥发得彻底", "白如白忙", "莫名被摧毁"],
             tags: ["冬天"]),
        Song(id: "burujian", title: "不如不见", lyricist: "林夕", album: "What's Going On...?", year: 2006,
             segments: ["头沾湿无可避免", "伦敦总依恋雨点", "乘早机忍耐着呵欠", "完全为见你一面"],
             tags: ["雨", "谷雨"]),
        Song(id: "luohualiushui", title: "落花流水", lyricist: "黄伟文", album: "What's Going On...?", year: 2006,
             segments: ["流水像清葱", "水点蒸发变做白虹", "花瓣飞", "这一趟旅行若算开心"],
             tags: ["秋分", "秋天"]),
        Song(id: "huangsedamen", title: "黄色大门", lyricist: "黄伟文", album: "What's Going On...?", year: 2006,
             segments: ["孩童只盼望欢乐", "大人只知道期望", "为何都不大懂得", "努力体恤对方"],
             tags: ["儿童节"]),
        Song(id: "kuaile", title: "我的快乐时代", lyricist: "林夕", album: "天佑爱人", year: 1999,
             segments: ["让我有个美满旅程", "让我记着有多高兴", "让我有勇气去喊停", "没有结局也可即兴"],
             tags: ["立春", "春天"]),
        Song(id: "jinri", title: "今日", lyricist: "林夕", album: "天佑爱人", year: 1999,
             segments: ["今日我", "心照啦", "怀念昨日", "所有美好"],
             tags: ["元旦", "新年"]),
        Song(id: "huangjin", title: "黄金时代", lyricist: "黄伟文", album: "U87", year: 2005,
             segments: ["黄金广场内分手", "在时代门外再聚", "谁都只得那双手", "靠拥抱亦难任你拥有"],
             tags: ["国庆", "秋天"]),
        Song(id: "xiyang", title: "夕阳无限好", lyricist: "林夕", album: "U87", year: 2005,
             segments: ["夕阳无限好", "天色已黄昏", "本想去凭爱去换最灿烂一生", "想不到长吻带来更永恒伤感"],
             tags: ["夏至", "夏天"]),
        Song(id: "putao", title: "葡萄成熟时", lyricist: "黄伟文", album: "U87", year: 2005,
             segments: ["差不多冬至", "一早一晚还是有雨", "当时得令葡萄", "熟透时"],
             tags: ["冬至", "冬天"]),
        Song(id: "shengdanjie", title: "圣诞结", lyricist: "黄伟文", album: "Time Flies", year: 2010,
             segments: ["我住的城市从不下雪", "记忆却堆满冷的感觉", "思念的旺季", "霓虹扫过喧哗的街"],
             tags: ["圣诞", "冬天"]),
        Song(id: "luyizhizai", title: "路一直都在", lyricist: "吴向飞", album: "上五楼的快活", year: 2009,
             segments: ["路一直都在", "只要我们都还在", "路一直都在", "勇敢去闯"],
             tags: ["劳动节"]),
        Song(id: "xindejuli", title: "心的距离", lyricist: "林夕", album: "上五楼的快活", year: 2009,
             segments: ["我跟你本应", "各生各的命", "原来绝配", "犯众憎"],
             tags: ["情人节"]),
        Song(id: "gudutange", title: "孤独探戈", lyricist: "林夕", album: "？", year: 2011,
             segments: ["情人若孤独地跳探戈", "记得把步调放慢", "两个人", "偏偏孤单"],
             tags: ["夜晚"]),
        Song(id: "liuyuefeishuang", title: "六月飞霜", lyricist: "林夕", album: "Stranger Under My Skin", year: 2011,
             segments: ["六月飞霜", "人人热情被雪藏", "这失意有谁来", "共享"],
             tags: ["夏天"]),
        Song(id: "women", title: "我们", lyricist: "葛大为", album: "C'mon In~", year: 2017,
             segments: ["该说的话好好说", "该体谅的不执着", "我怀念的", "是无话不说"],
             tags: ["朋友"]),
        Song(id: "jianyueguang", title: "谁来剪月光", lyricist: "易家扬", album: "C'mon In~", year: 2017,
             segments: ["谁来剪月光", "剪一段时光", "融进这晚上", "化作你的模样"],
             tags: ["中秋"]),
        Song(id: "meiniangtian", title: "每一个明天", lyricist: "林夕", album: "天佑爱人", year: 1999,
             segments: ["每一个明天", "都有不一样的我", "每一个明天", "都值得期待"],
             tags: ["春节", "新年", "元宵"]),
        Song(id: "yuxinchangzai", title: "与你常在", lyricist: "林夕", album: "L.O.V.E.", year: 2018,
             segments: ["在一起", "会多美", "在一起", "多好"],
             tags: ["母亲节", "感恩"]),
    ]

    static var songs: [Song] {
        easonSongs + easonExtraSongs + jackySongs + jackyExtraSongs + ronaldSongs + ronaldExtraSongs + leslieSongs + leslieExtraSongs + garethSongs + garethExtraSongs + jokerSongs + jokerExtraSongs + jasonSongs + jasonExtraSongs + deanSongs + deanExtraSongs + ronghaoSongs + ronghaoExtraSongs + ericSongs + ericExtraSongs
    }

    static func songs(for singer: Singer) -> [Song] {
        switch singer {
        case .eason: return easonSongs + easonExtraSongs
        case .jacky: return jackySongs + jackyExtraSongs
        case .ronald: return ronaldSongs + ronaldExtraSongs
        case .leslie: return leslieSongs + leslieExtraSongs
        case .gareth: return garethSongs + garethExtraSongs
        case .joker: return jokerSongs + jokerExtraSongs
        case .jason: return jasonSongs + jasonExtraSongs
        case .dean: return deanSongs + deanExtraSongs
        case .ronghao: return ronghaoSongs + ronghaoExtraSongs
        case .eric: return ericSongs + ericExtraSongs
        }
    }

    static var albums: [(name: String, year: Int, songs: [Song])] { albums(for: .eason) }

    /// 收录数：只数个数，不拼数组（设置页歌手列表用）
    static func count(for singer: Singer) -> Int {
        switch singer {
        case .eason: return easonSongs.count + easonExtraSongs.count
        case .jacky: return jackySongs.count + jackyExtraSongs.count
        case .ronald: return ronaldSongs.count + ronaldExtraSongs.count
        case .leslie: return leslieSongs.count + leslieExtraSongs.count
        case .gareth: return garethSongs.count + garethExtraSongs.count
        case .joker: return jokerSongs.count + jokerExtraSongs.count
        case .jason: return jasonSongs.count + jasonExtraSongs.count
        case .dean: return deanSongs.count + deanExtraSongs.count
        case .ronghao: return ronghaoSongs.count + ronghaoExtraSongs.count
        case .eric: return ericSongs.count + ericExtraSongs.count
        }
    }

    static func albums(for singer: Singer) -> [(name: String, year: Int, songs: [Song])] {
        var order: [String] = []
        var map: [String: [Song]] = [:]
        for s in songs(for: singer) {
            if map[s.album] == nil { order.append(s.album) }
            map[s.album, default: []].append(s)
        }
        return order.map { name in
            let list = map[name] ?? []
            // 同名专辑个别曲目年份写法不一时，取出现最多的年份
            let yearCounts = Dictionary(grouping: list, by: \.year).mapValues(\.count)
            let year = yearCounts.max { ($0.value, -$0.key) < ($1.value, -$1.key) }?.key ?? 0
            return (name: name, year: year, songs: list)
        }
    }

    static func song(id: String) -> Song? { songs.first { $0.id == id } }
}
