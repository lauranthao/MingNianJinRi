import SwiftUI

/// 专辑封面：按 covers4 样图风格预生成的墨线肖像（每位歌手两张不同姿势，
/// 存 Assets.xcassets 的 cover-<singer>-a/b），App 内按「歌手 + 专辑」种子
/// 智能组合：选姿势、左右翻转、缩放偏移、标题位置、道具母题、地面线——
/// 同一专辑稳定不变，不同专辑每张不同，新增专辑自动生成。
/// 三色：米白底 / 黑墨 / 橙；专辑名楷体大字 + 橙色刷痕 + 极小英文名。
struct DoodleCover: View {
    let title: String
    let year: Int
    var seedSalt: String = ""      // Singer.rawValue
    var singerName: String = ""

    private var seed: Int {
        (seedSalt + "|" + title).unicodeScalars.reduce(7) { $0 &* 31 &+ Int($1.value) }
    }
    private var singer: Singer { Singer(rawValue: seedSalt) ?? .eason }

    /// 姿势：每位歌手 a/b 两张，种子选
    private var poseSuffix: String { (seed / 3).magnitude % 2 == 0 ? "a" : "b" }
    /// 左右翻转
    private var flipped: Bool { (seed / 5).magnitude % 2 == 1 }
    /// 标题位置：左 / 中 / 右
    private var titleLayout: Int { Int((seed / 7).magnitude % 3) }
    /// 肖像缩放 0.90…0.99（头顶给标题留白）
    private var portraitScale: CGFloat { 0.90 + CGFloat((seed / 11).magnitude % 10) / 100 }
    /// 肖像横向偏移 -0.045…0.045（相对边长）
    private var portraitOffsetX: CGFloat { CGFloat(Int((seed / 13).magnitude % 10) - 5) / 110 }
    /// 道具母题：专辑名关键词优先，种子兜底
    private var prop: Prop { Prop.forTitle(title, seed: seed) }

    private var englishName: String {
        switch singer {
        case .eason: return "EASON CHAN"
        case .jacky: return "JACKY CHEUNG"
        case .ronald: return "RONALD CHENG"
        case .leslie: return "LESLIE CHEUNG"
        case .gareth: return "GARETH.T"
        case .joker: return "JOKER XUE"
        case .jason: return "JASON ZHANG"
        case .dean: return "DEAN TING"
        case .ronghao: return "LI RONGHAO"
        case .eric: return "ERIC CHOU"
        }
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack(alignment: .top) {
                Theme.coverPaper

                // 肖像（透明底，贴纸式悬浮在纸面上；下缘裁到地面线处）
                Image("cover-\(singer.rawValue)-\(poseSuffix)")
                    .resizable()
                    .scaledToFit()
                    .frame(width: w * portraitScale, height: w * portraitScale)
                    .scaleEffect(x: flipped ? -1 : 1, y: 1)
                    .offset(x: w * portraitOffsetX, y: w * 0.065)
                    .frame(width: w, height: w * 0.935, alignment: .top)
                    .clipped()

                // 道具母题 + 底部粗黑地面线
                Canvas { ctx, size in
                    drawProp(ctx, size)
                    drawGroundLine(ctx, size)
                }

                // 专辑名 + 英文名
                VStack(alignment: titleAlignment, spacing: w * 0.014) {
                    Text(title)
                        .font(.custom("STKaiti", size: titleSize(w)))
                        .fontWeight(.bold)
                        .foregroundStyle(Theme.coverInk)
                        .lineLimit(2)
                        .minimumScaleFactor(0.45)
                        .multilineTextAlignment(titleTextAlignment)
                        .rotationEffect(.degrees(Double(seed.magnitude % 5) - 2))
                    // 橙色刷痕
                    Capsule()
                        .fill(Theme.orange)
                        .frame(width: w * 0.16, height: max(2, w * 0.011))
                        .rotationEffect(.degrees(-2))
                    if w > 80 {
                        Text(englishName)
                            .font(.system(size: w * 0.038, weight: .semibold, design: .monospaced))
                            .tracking(w * 0.016)
                            .foregroundStyle(Theme.coverInk.opacity(0.72))
                    }
                    Spacer()
                    if w > 110 {
                        Text("\(year)")
                            .font(.system(size: w * 0.042, weight: .bold, design: .monospaced))
                            .foregroundStyle(Theme.coverMuted)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                .frame(maxWidth: .infinity, alignment: titleFrameAlignment)
                .padding(.horizontal, w * 0.07)
                .padding(.top, w * 0.045)
                .padding(.bottom, w * 0.035)
            }
            .frame(width: w, height: geo.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var titleAlignment: HorizontalAlignment {
        switch titleLayout {
        case 0: return .leading
        case 1: return .center
        default: return .trailing
        }
    }
    private var titleTextAlignment: TextAlignment {
        switch titleLayout {
        case 0: return .leading
        case 1: return .center
        default: return .trailing
        }
    }
    private var titleFrameAlignment: Alignment {
        switch titleLayout {
        case 0: return .topLeading
        case 1: return .top
        default: return .topTrailing
        }
    }

    private func titleSize(_ w: CGFloat) -> CGFloat {
        let n = title.count
        if n <= 3 { return w * 0.17 }
        if n <= 5 { return w * 0.14 }
        if n <= 8 { return w * 0.112 }
        if n <= 12 { return w * 0.094 }
        return w * 0.08
    }

    // MARK: - 地面线（ tapered 刷痕式粗黑横线）

    private func drawGroundLine(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height
        let y = h * 0.93
        let inset = w * (0.05 + 0.03 * CGFloat((seed / 19).magnitude % 3) / 2)
        var line = Path()
        line.move(to: CGPoint(x: inset, y: y))
        line.addQuadCurve(to: CGPoint(x: w - inset * 0.8, y: y - h * 0.004),
                          control: CGPoint(x: w / 2, y: y + h * 0.006))
        line.addQuadCurve(to: CGPoint(x: inset, y: y),
                          control: CGPoint(x: w / 2, y: y + h * 0.016))
        ctx.fill(line, with: .color(Theme.coverInk))
    }

    // MARK: - 道具母题（画在标题对侧留白处）

    private func drawProp(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width
        let ink = Theme.coverInk, orange = Theme.orange
        // 标题在左则道具在右，反之亦然；标题居中时按种子选边
        let propOnRight = titleLayout == 0 || (titleLayout == 1 && (seed / 23).magnitude % 2 == 0)
        let cx = w * (propOnRight ? 0.87 : 0.13)
        let cy = w * 0.42
        let r = w * 0.055
        let lw = max(1.6, w * 0.009)

        switch prop {
        case .volumeBars:
            for i in 0..<5 {
                let bh = w * (0.05 + 0.028 * Double(i % 3) + 0.012 * Double(i))
                let bx = cx + CGFloat(i - 2) * w * 0.032
                ctx.fill(Path(roundedRect: CGRect(x: bx - w * 0.009, y: cy + w * 0.09 - bh,
                                                  width: w * 0.018, height: bh),
                              cornerRadius: w * 0.006),
                         with: .color(i == 3 ? orange : ink))
            }
        case .moon:
            var crescent = Path()
            crescent.addArc(center: CGPoint(x: cx, y: cy), radius: r * 1.15,
                            startAngle: .degrees(-75), endAngle: .degrees(75), clockwise: false)
            crescent.addArc(center: CGPoint(x: cx + r * 0.62, y: cy), radius: r * 0.95,
                            startAngle: .degrees(60), endAngle: .degrees(-60), clockwise: true)
            crescent.closeSubpath()
            ctx.fill(crescent, with: .color(orange))
            drawStar(ctx, at: CGPoint(x: cx + r * 1.5, y: cy - r * 1.2), r: r * 0.42, color: ink.opacity(0.8))
        case .star:
            drawStar(ctx, at: CGPoint(x: cx, y: cy), r: r * 1.25, color: orange)
            drawStar(ctx, at: CGPoint(x: cx - r * 1.3, y: cy + r * 1.5), r: r * 0.6, color: ink.opacity(0.75))
        case .note:
            drawNote(ctx, at: CGPoint(x: cx - r * 0.7, y: cy + r * 0.6), scale: w * 0.00042, color: orange)
            drawNote(ctx, at: CGPoint(x: cx + r * 0.9, y: cy - r * 0.5), scale: w * 0.0003, color: ink)
        case .heart:
            drawHeart(ctx, at: CGPoint(x: cx, y: cy), r: r * 1.1, color: orange)
        case .sun:
            for i in 0..<8 {
                let a = Double(i) / 8 * 2 * Double.pi
                var ray = Path()
                ray.move(to: CGPoint(x: cx + cos(a) * r * 1.45, y: cy + sin(a) * r * 1.45))
                ray.addLine(to: CGPoint(x: cx + cos(a) * r * 1.9, y: cy + sin(a) * r * 1.9))
                ctx.stroke(ray, with: .color(orange), style: StrokeStyle(lineWidth: lw, lineCap: .round))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
                     with: .color(orange))
        case .flower:
            for i in 0..<5 {
                let a = Double(i) / 5 * 2 * Double.pi - Double.pi / 2
                let p = CGPoint(x: cx + cos(a) * r * 0.85, y: cy + sin(a) * r * 0.85)
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - r * 0.62, y: p.y - r * 0.62,
                                                width: r * 1.24, height: r * 1.24)),
                         with: .color(orange.opacity(0.9)))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: cx - r * 0.42, y: cy - r * 0.42,
                                            width: r * 0.84, height: r * 0.84)),
                     with: .color(ink))
        case .lightning:
            var bolt = Path()
            bolt.move(to: CGPoint(x: cx + r * 0.45, y: cy - r * 1.5))
            bolt.addLine(to: CGPoint(x: cx - r * 0.65, y: cy + r * 0.15))
            bolt.addLine(to: CGPoint(x: cx - r * 0.05, y: cy + r * 0.15))
            bolt.addLine(to: CGPoint(x: cx - r * 0.45, y: cy + r * 1.5))
            bolt.addLine(to: CGPoint(x: cx + r * 0.95, y: cy - r * 0.25))
            bolt.addLine(to: CGPoint(x: cx + r * 0.25, y: cy - r * 0.25))
            bolt.closeSubpath()
            ctx.fill(bolt, with: .color(orange))
        case .vinyl:
            ctx.fill(Path(ellipseIn: CGRect(x: cx - r * 1.3, y: cy - r * 1.3,
                                            width: r * 2.6, height: r * 2.6)),
                     with: .color(ink))
            ctx.fill(Path(ellipseIn: CGRect(x: cx - r * 0.45, y: cy - r * 0.45,
                                            width: r * 0.9, height: r * 0.9)),
                     with: .color(orange))
            ctx.fill(Path(ellipseIn: CGRect(x: cx - 2, y: cy - 2, width: 4, height: 4)),
                     with: .color(Theme.coverPaper))
        case .grapes:
            let rows = [3, 4, 3, 2, 1]
            for (row, count) in rows.enumerated() {
                for i in 0..<count {
                    let gx = cx + (CGFloat(i) - CGFloat(count - 1) / 2) * r * 0.72
                    let gy = cy - r * 1.1 + CGFloat(row) * r * 0.62
                    let gr = r * 0.4
                    ctx.fill(Path(ellipseIn: CGRect(x: gx - gr, y: gy - gr, width: gr * 2, height: gr * 2)),
                             with: .color(orange))
                    ctx.stroke(Path(ellipseIn: CGRect(x: gx - gr, y: gy - gr, width: gr * 2, height: gr * 2)),
                               with: .color(ink.opacity(0.55)), lineWidth: lw * 0.6)
                }
            }
            var vine = Path()
            vine.move(to: CGPoint(x: cx, y: cy - r * 1.45))
            vine.addQuadCurve(to: CGPoint(x: cx + r * 0.9, y: cy - r * 2.0),
                              control: CGPoint(x: cx + r * 0.2, y: cy - r * 2.1))
            ctx.stroke(vine, with: .color(ink), style: StrokeStyle(lineWidth: lw, lineCap: .round))
        case .rose:
            var stem = Path()
            stem.move(to: CGPoint(x: cx, y: cy + r * 1.9))
            stem.addQuadCurve(to: CGPoint(x: cx, y: cy), control: CGPoint(x: cx + r * 0.45, y: cy + r))
            ctx.stroke(stem, with: .color(ink), style: StrokeStyle(lineWidth: lw, lineCap: .round))
            for i in 0..<3 {
                let rr = r * (0.95 - 0.26 * Double(i))
                ctx.stroke(Path(ellipseIn: CGRect(x: cx - rr, y: cy - rr, width: rr * 2, height: rr * 2)),
                           with: .color(orange), lineWidth: lw * 1.15)
            }
            ctx.fill(Path(ellipseIn: CGRect(x: cx - r * 0.2, y: cy - r * 0.2,
                                            width: r * 0.4, height: r * 0.4)),
                     with: .color(orange))
        case .tear:
            var tear = Path()
            tear.move(to: CGPoint(x: cx, y: cy - r * 1.35))
            tear.addQuadCurve(to: CGPoint(x: cx + r * 0.72, y: cy + r * 0.55),
                              control: CGPoint(x: cx + r * 0.85, y: cy - r * 0.15))
            tear.addQuadCurve(to: CGPoint(x: cx - r * 0.72, y: cy + r * 0.55),
                              control: CGPoint(x: cx, y: cy + r * 1.35))
            tear.addQuadCurve(to: CGPoint(x: cx, y: cy - r * 1.35),
                              control: CGPoint(x: cx - r * 0.85, y: cy - r * 0.15))
            ctx.fill(tear, with: .color(orange))
        case .santaHat:
            var hat = Path()
            hat.move(to: CGPoint(x: cx - r * 1.1, y: cy + r * 0.7))
            hat.addQuadCurve(to: CGPoint(x: cx + r * 1.25, y: cy - r * 0.9),
                             control: CGPoint(x: cx + r * 0.1, y: cy - r * 1.5))
            hat.addLine(to: CGPoint(x: cx + r * 0.95, y: cy + r * 0.7))
            hat.closeSubpath()
            ctx.fill(hat, with: .color(orange))
            ctx.fill(Path(roundedRect: CGRect(x: cx - r * 1.2, y: cy + r * 0.55,
                                              width: r * 2.4, height: r * 0.5),
                          cornerRadius: r * 0.25), with: .color(Theme.coverPaper))
            ctx.stroke(Path(roundedRect: CGRect(x: cx - r * 1.2, y: cy + r * 0.55,
                                                width: r * 2.4, height: r * 0.5),
                            cornerRadius: r * 0.25), with: .color(ink.opacity(0.5)), lineWidth: lw * 0.7)
            ctx.fill(Path(ellipseIn: CGRect(x: cx + r * 1.05, y: cy - r * 1.15,
                                            width: r * 0.55, height: r * 0.55)),
                     with: .color(Theme.coverPaper))
            ctx.stroke(Path(ellipseIn: CGRect(x: cx + r * 1.05, y: cy - r * 1.15,
                                              width: r * 0.55, height: r * 0.55)),
                       with: .color(ink.opacity(0.5)), lineWidth: lw * 0.7)
        }
    }

    // MARK: - 小元素

    private func drawStar(_ ctx: GraphicsContext, at c: CGPoint, r: CGFloat, color: Color) {
        var p = Path()
        p.move(to: CGPoint(x: c.x, y: c.y - r))
        p.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y), control: CGPoint(x: c.x + r * 0.18, y: c.y - r * 0.18))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r), control: CGPoint(x: c.x + r * 0.18, y: c.y + r * 0.18))
        p.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y), control: CGPoint(x: c.x - r * 0.18, y: c.y + r * 0.18))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r), control: CGPoint(x: c.x - r * 0.18, y: c.y - r * 0.18))
        ctx.fill(p, with: .color(color))
    }

    private func drawHeart(_ ctx: GraphicsContext, at c: CGPoint, r: CGFloat, color: Color) {
        var p = Path()
        p.move(to: CGPoint(x: c.x, y: c.y + r * 0.95))
        p.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y - r * 0.25),
                       control: CGPoint(x: c.x - r * 1.05, y: c.y + r * 0.35))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r * 0.35),
                       control: CGPoint(x: c.x - r * 0.55, y: c.y - r * 1.05))
        p.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y - r * 0.25),
                       control: CGPoint(x: c.x + r * 0.55, y: c.y - r * 1.05))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r * 0.95),
                       control: CGPoint(x: c.x + r * 1.05, y: c.y + r * 0.35))
        ctx.fill(p, with: .color(color))
    }

    private func drawNote(_ ctx: GraphicsContext, at origin: CGPoint, scale: CGFloat, color: Color) {
        let w = 340 * scale, h = 260 * scale
        ctx.fill(Path(ellipseIn: CGRect(x: origin.x, y: origin.y, width: w, height: h)), with: .color(color))
        var stem = Path()
        stem.move(to: CGPoint(x: origin.x + w * 0.92, y: origin.y + h * 0.4))
        stem.addLine(to: CGPoint(x: origin.x + w * 0.92, y: origin.y - h * 2.6))
        ctx.stroke(stem, with: .color(color), style: StrokeStyle(lineWidth: 70 * scale, lineCap: .round))
        var flag = Path()
        flag.move(to: CGPoint(x: origin.x + w * 0.92, y: origin.y - h * 2.6))
        flag.addQuadCurve(to: CGPoint(x: origin.x + w * 1.9, y: origin.y - h * 1.7),
                          control: CGPoint(x: origin.x + w * 1.8, y: origin.y - h * 2.5))
        flag.addQuadCurve(to: CGPoint(x: origin.x + w * 0.92, y: origin.y - h * 1.5),
                          control: CGPoint(x: origin.x + w * 1.5, y: origin.y - h * 1.9))
        flag.closeSubpath()
        ctx.fill(flag, with: .color(color))
    }
}

// MARK: - 道具池（专辑名关键词优先，种子兜底）

private enum Prop: CaseIterable {
    case volumeBars, grapes, rose, moon, star, note, tear, lightning, santaHat, heart, sun, vinyl, flower

    static func forTitle(_ title: String, seed: Int) -> Prop {
        let keywords: [(String, Prop)] = [
            ("葡萄", .grapes), ("玫瑰", .rose), ("月", .moon), ("星", .star),
            ("泪", .tear), ("哭", .tear), ("圣诞", .santaHat), ("雪", .santaHat),
            ("爱", .heart), ("心", .heart), ("吻", .heart), ("太阳", .sun), ("晴", .sun),
            ("花", .flower), ("春", .flower), ("闪电", .lightning), ("雷", .lightning),
            ("唱片", .vinyl), ("黑胶", .vinyl), ("歌", .note), ("乐", .note),
        ]
        for (word, prop) in keywords where title.contains(word) { return prop }
        return Prop.allCases[Int((seed / 17).magnitude) % Prop.allCases.count]
    }
}
