import SwiftUI

/// App 智能生成封面（不是预置死图）：按「歌手 + 专辑」种子在 Canvas 实时绘制。
/// 风格对齐写真版样图：Q 版手绘涂鸦肖像、大头、粗黑马克笔线条、脸衣大面积留白、
/// 严格三色（米白底 / 黑 / 橙）、无边框贴纸悬浮、底部粗黑横线、
/// 专辑名头顶手写粗黑字 + 极小全大写英文名。
/// 每位歌手独立脸型/发型/五官特征参数；姿势池、道具池（专辑名关键词优先）、
/// 构图池、服装池按种子组合——同一专辑稳定不变，不同专辑每张不同，新增专辑自动生成。
struct DoodleCover: View {
    let title: String
    let year: Int
    var seedSalt: String = ""      // Singer.rawValue
    var singerName: String = ""

    private var seed: Int {
        (seedSalt + "|" + title).unicodeScalars.reduce(7) { $0 &* 31 &+ Int($1.value) }
    }
    private var singer: Singer { Singer(rawValue: seedSalt) ?? .eason }
    private var face: FaceSpec { FaceSpec.forSinger(singer) }

    /// 姿势池（种子选）
    private var pose: Int { Int((seed / 3).magnitude % 10) }
    /// 构图池：人物偏左/居中/偏右/偏下
    private var layout: Int { Int((seed / 30).magnitude % 4) }
    /// 服装池（种子 + 年代）
    private var outfit: Int { Int((seed / 120 + year).magnitude % 6) }
    /// 道具：专辑名关键词优先，种子兜底
    private var prop: Prop { Prop.forTitle(title, seed: seed) }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack {
                Theme.paper
                Canvas { ctx, size in
                    drawCover(ctx, size)
                }
                // 专辑名（头顶）+ 英文名小字
                VStack(spacing: w * 0.012) {
                    Text(title)
                        .font(.system(size: titleSize(w), weight: .black, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(2)
                        .minimumScaleFactor(0.5)
                        .multilineTextAlignment(.center)
                        .rotationEffect(.degrees(Double(seed.magnitude % 5) - 2))
                    if w > 80 {
                        HStack(spacing: w * 0.02) {
                            Circle().fill(Theme.orange).frame(width: w * 0.014, height: w * 0.014)
                            Text(face.englishName)
                                .font(.system(size: w * 0.042, weight: .bold, design: .monospaced))
                                .tracking(w * 0.018)
                                .foregroundStyle(Theme.ink.opacity(0.75))
                            Circle().fill(Theme.orange).frame(width: w * 0.014, height: w * 0.014)
                        }
                    }
                    Spacer()
                    if w > 110 {
                        Text("\(year)")
                            .font(.system(size: w * 0.045, weight: .bold, design: .monospaced))
                            .foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                .padding(.horizontal, w * 0.07)
                .padding(.top, w * 0.055)
                .padding(.bottom, w * 0.04)
            }
            .frame(width: w, height: geo.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.ink.opacity(0.18), lineWidth: 1.2))
        .shadow(color: .black.opacity(0.08), radius: 5, y: 3)
    }

    private func titleSize(_ w: CGFloat) -> CGFloat {
        let n = title.count
        if n <= 3 { return w * 0.16 }
        if n <= 5 { return w * 0.13 }
        if n <= 8 { return w * 0.105 }
        if n <= 12 { return w * 0.088 }
        return w * 0.076
    }

    // MARK: - 主绘制

    private func drawCover(_ ctx: GraphicsContext, _ size: CGSize) {
        let rng = SeededRNG(seed: UInt64(seed.magnitude) &+ 1)
        let w = size.width, h = size.height
        let ink = Theme.ink, orange = Theme.orange

        // 纸纹点
        for _ in 0..<36 {
            let px = rng.next() * w, py = rng.next() * h
            let r = 0.8 + rng.next() * 1.5
            ctx.fill(Path(ellipseIn: CGRect(x: px, y: py, width: r * 2, height: r * 2)),
                     with: .color(ink.opacity(0.08)))
        }

        // 构图：人物中心
        let cx: CGFloat
        switch layout {
        case 0: cx = w * 0.40
        case 1: cx = w * 0.60
        case 2: cx = w * 0.50
        default: cx = w * 0.50
        }
        let headCY = h * (layout == 3 ? 0.56 : 0.52)
        let headW = w * 0.44 * face.faceWidth
        let headH = headW * face.faceHeight
        let tilt = Double((seed / 7).magnitude % 9) - 4   // 头微倾 -4°…4°

        // 背景道具（音量柱/月亮等先画在人物后）
        drawProp(ctx, size, center: CGPoint(x: cx, y: headCY), headW: headW, behind: true, rng: rng)

        var g = ctx
        g.translateBy(x: cx, y: headCY)
        g.rotate(by: .degrees(tilt))
        g.translateBy(x: -cx, y: -headCY)

        drawBody(g, size, cx: cx, headCY: headCY, headW: headW, headH: headH)
        drawHead(g, size, cx: cx, cy: headCY, headW: headW, headH: headH, rng: rng)
        drawArmsAndProp(g, size, cx: cx, headCY: headCY, headW: headW, headH: headH)

        // 前景道具（捧物/玫瑰等）
        drawProp(ctx, size, center: CGPoint(x: cx, y: headCY), headW: headW, behind: false, rng: rng)

        // 底部粗黑横线（地面）
        let lineY = h * 0.925
        let inset = w * (0.06 + 0.05 * rng.next())
        var ground = Path()
        ground.move(to: CGPoint(x: inset, y: lineY))
        ground.addLine(to: CGPoint(x: w - inset * 0.7, y: lineY + h * 0.004 * (rng.next() - 0.5)))
        ctx.stroke(ground, with: .color(ink),
                   style: StrokeStyle(lineWidth: max(2.5, w * 0.016), lineCap: .round))

        // 橙色小符号点缀
        _ = orange
        for _ in 0..<3 {
            let px = w * (0.08 + 0.84 * rng.next())
            let py = h * (0.24 + 0.5 * rng.next())
            if abs(px - cx) > headW * 0.75 {
                drawStar(ctx, at: CGPoint(x: px, y: py), r: w * 0.018, color: orange.opacity(0.85))
            }
        }
    }

    // MARK: - 头

    private func drawHead(_ ctx: GraphicsContext, _ size: CGSize, cx: CGFloat, cy: CGFloat,
                          headW: CGFloat, headH: CGFloat, rng: SeededRNG) {
        let ink = Theme.ink, orange = Theme.orange
        let lw = max(2.2, size.width * 0.014)   // 马克笔线宽
        let top = cy - headH / 2, bottom = cy + headH / 2

        // 招风耳（陈奕迅等）
        if face.protrudingEars {
            for side in [-1.0, 1.0] {
                let ex = cx + CGFloat(side) * headW * 0.52
                let ear = Path(ellipseIn: CGRect(x: ex - headW * 0.09, y: cy - headH * 0.02,
                                                 width: headW * 0.18, height: headH * 0.24))
                ctx.fill(ear, with: .color(Theme.paper))
                ctx.stroke(ear, with: .color(ink), lineWidth: lw)
            }
        }

        // 脸型：宽窄/长短/下巴尖圆按歌手参数，留白填充
        var facePath = Path()
        let chinW = headW * face.chinWidth
        facePath.move(to: CGPoint(x: cx - headW / 2, y: cy - headH * 0.18))
        facePath.addQuadCurve(to: CGPoint(x: cx - chinW / 2, y: bottom - headH * 0.06),
                              control: CGPoint(x: cx - headW * 0.52, y: cy + headH * 0.28))
        facePath.addQuadCurve(to: CGPoint(x: cx + chinW / 2, y: bottom - headH * 0.06),
                              control: CGPoint(x: cx, y: bottom + headH * 0.05))
        facePath.addQuadCurve(to: CGPoint(x: cx + headW / 2, y: cy - headH * 0.18),
                              control: CGPoint(x: cx + headW * 0.52, y: cy + headH * 0.28))
        facePath.addQuadCurve(to: CGPoint(x: cx - headW / 2, y: cy - headH * 0.18),
                              control: CGPoint(x: cx, y: top - headH * 0.10))
        ctx.fill(facePath, with: .color(Theme.paper))
        ctx.stroke(facePath, with: .color(ink),
                   style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))

        drawHair(ctx, cx: cx, cy: cy, headW: headW, headH: headH, lw: lw)

        // 眉毛
        let eyeY = cy + headH * 0.02
        let eyeDX = headW * 0.21
        for side in [-1.0, 1.0] {
            var brow = Path()
            let bx = cx + CGFloat(side) * eyeDX
            let lift = face.browLift * headH
            brow.move(to: CGPoint(x: bx - headW * 0.11, y: eyeY - headH * 0.13 + lift * 0.4))
            brow.addQuadCurve(to: CGPoint(x: bx + headW * 0.11, y: eyeY - headH * 0.13 - lift * CGFloat(side) * 0.3),
                              control: CGPoint(x: bx, y: eyeY - headH * (0.13 + face.browArch)))
            ctx.stroke(brow, with: .color(ink),
                       style: StrokeStyle(lineWidth: lw * face.browWeight, lineCap: .round))
        }

        // 眼睛：圆黑眼 / 丹凤眼 / 眯眯眼 / 闭眼唱
        let closed = (pose == 0)   // 举麦侧唱闭眼
        for side in [-1.0, 1.0] {
            let ex = cx + CGFloat(side) * eyeDX
            if closed {
                var lid = Path()
                lid.move(to: CGPoint(x: ex - headW * 0.09, y: eyeY))
                lid.addQuadCurve(to: CGPoint(x: ex + headW * 0.09, y: eyeY),
                                 control: CGPoint(x: ex, y: eyeY + headH * 0.045))
                ctx.stroke(lid, with: .color(ink), style: StrokeStyle(lineWidth: lw, lineCap: .round))
            } else if face.eyeStyle == .phoenix {
                var eye = Path()
                eye.move(to: CGPoint(x: ex - headW * 0.10, y: eyeY + headH * 0.01))
                eye.addQuadCurve(to: CGPoint(x: ex + headW * 0.11, y: eyeY - headH * 0.035),
                                 control: CGPoint(x: ex, y: eyeY - headH * 0.055))
                eye.addQuadCurve(to: CGPoint(x: ex - headW * 0.10, y: eyeY + headH * 0.01),
                                 control: CGPoint(x: ex, y: eyeY + headH * 0.045))
                ctx.fill(eye, with: .color(ink))
            } else if face.eyeStyle == .narrow {
                var eye = Path()
                eye.move(to: CGPoint(x: ex - headW * 0.09, y: eyeY))
                eye.addQuadCurve(to: CGPoint(x: ex + headW * 0.09, y: eyeY),
                                 control: CGPoint(x: ex, y: eyeY - headH * 0.03))
                ctx.stroke(eye, with: .color(ink), style: StrokeStyle(lineWidth: lw * 1.1, lineCap: .round))
                ctx.fill(Path(ellipseIn: CGRect(x: ex - headW * 0.022, y: eyeY - headH * 0.012,
                                                width: headW * 0.044, height: headH * 0.036)),
                         with: .color(ink))
            } else {
                let er = headW * 0.052
                ctx.fill(Path(ellipseIn: CGRect(x: ex - er, y: eyeY - er * 1.15,
                                                width: er * 2, height: er * 2.3)),
                         with: .color(ink))
                let hr = er * 0.34
                ctx.fill(Path(ellipseIn: CGRect(x: ex - hr + er * 0.3, y: eyeY - er * 0.75,
                                                width: hr * 2, height: hr * 2)),
                         with: .color(Theme.paper))
            }
        }

        // 眼镜（汤令山圆框 / 丁世光方框 / 薛之谦偶尔）
        if face.glasses != .none {
            for side in [-1.0, 1.0] {
                let ex = cx + CGFloat(side) * eyeDX
                let gr = headW * 0.145
                let rect = CGRect(x: ex - gr, y: eyeY - gr * 0.92, width: gr * 2, height: gr * 1.84)
                let lens = face.glasses == .round
                    ? Path(ellipseIn: rect)
                    : Path(roundedRect: rect, cornerRadius: gr * 0.35)
                ctx.stroke(lens, with: .color(ink), lineWidth: lw * 0.9)
            }
            var bridge = Path()
            bridge.move(to: CGPoint(x: cx - eyeDX + headW * 0.145, y: eyeY - headH * 0.02))
            bridge.addLine(to: CGPoint(x: cx + eyeDX - headW * 0.145, y: eyeY - headH * 0.02))
            ctx.stroke(bridge, with: .color(ink), lineWidth: lw * 0.9)
        }

        // 鼻子（大小按歌手：张学友大鼻、陈奕迅宽鼻）
        let noseY = cy + headH * 0.16
        var nose = Path()
        nose.move(to: CGPoint(x: cx + headW * 0.02, y: eyeY + headH * 0.06))
        nose.addQuadCurve(to: CGPoint(x: cx - headW * face.noseWidth, y: noseY),
                          control: CGPoint(x: cx + headW * face.noseWidth * 1.15, y: noseY - headH * 0.05))
        nose.addQuadCurve(to: CGPoint(x: cx + headW * face.noseWidth * 0.8, y: noseY + headH * 0.012),
                          control: CGPoint(x: cx, y: noseY + headH * 0.045))
        ctx.stroke(nose, with: .color(ink), style: StrokeStyle(lineWidth: lw * 0.9, lineCap: .round))

        // 法令纹（张学友）
        if face.nasolabial {
            for side in [-1.0, 1.0] {
                var line = Path()
                line.move(to: CGPoint(x: cx + CGFloat(side) * headW * 0.13, y: noseY + headH * 0.02))
                line.addQuadCurve(to: CGPoint(x: cx + CGFloat(side) * headW * 0.20, y: noseY + headH * 0.17),
                                  control: CGPoint(x: cx + CGFloat(side) * headW * 0.19, y: noseY + headH * 0.09))
                ctx.stroke(line, with: .color(ink.opacity(0.65)), lineWidth: lw * 0.65)
            }
        }

        // 嘴：露齿笑 / 微笑 / 薄唇 / 唇形分明
        let mouthY = cy + headH * 0.30
        switch face.mouthStyle {
        case .toothy:
            var mouth = Path()
            mouth.move(to: CGPoint(x: cx - headW * 0.17, y: mouthY))
            mouth.addQuadCurve(to: CGPoint(x: cx + headW * 0.17, y: mouthY),
                               control: CGPoint(x: cx, y: mouthY + headH * 0.17))
            mouth.addQuadCurve(to: CGPoint(x: cx - headW * 0.17, y: mouthY),
                               control: CGPoint(x: cx, y: mouthY + headH * 0.045))
            ctx.fill(mouth, with: .color(Theme.paper))
            ctx.stroke(mouth, with: .color(ink), lineWidth: lw * 0.9)
            for i in -1...1 {
                var tooth = Path()
                tooth.move(to: CGPoint(x: cx + CGFloat(i) * headW * 0.085, y: mouthY + headH * 0.028))
                tooth.addLine(to: CGPoint(x: cx + CGFloat(i) * headW * 0.085, y: mouthY + headH * 0.085))
                ctx.stroke(tooth, with: .color(ink.opacity(0.6)), lineWidth: lw * 0.55)
            }
        case .defined:
            var lips = Path()
            lips.move(to: CGPoint(x: cx - headW * 0.13, y: mouthY))
            lips.addQuadCurve(to: CGPoint(x: cx, y: mouthY - headH * 0.028),
                              control: CGPoint(x: cx - headW * 0.06, y: mouthY - headH * 0.045))
            lips.addQuadCurve(to: CGPoint(x: cx + headW * 0.13, y: mouthY),
                              control: CGPoint(x: cx + headW * 0.06, y: mouthY - headH * 0.045))
            lips.addQuadCurve(to: CGPoint(x: cx - headW * 0.13, y: mouthY),
                              control: CGPoint(x: cx, y: mouthY + headH * 0.085))
            ctx.stroke(lips, with: .color(ink), style: StrokeStyle(lineWidth: lw * 0.95, lineCap: .round))
        case .thin:
            var mouth = Path()
            mouth.move(to: CGPoint(x: cx - headW * 0.12, y: mouthY))
            mouth.addQuadCurve(to: CGPoint(x: cx + headW * 0.12, y: mouthY - headH * 0.012),
                               control: CGPoint(x: cx, y: mouthY + headH * 0.035))
            ctx.stroke(mouth, with: .color(ink), style: StrokeStyle(lineWidth: lw, lineCap: .round))
        case .smile:
            var mouth = Path()
            mouth.move(to: CGPoint(x: cx - headW * 0.14, y: mouthY))
            mouth.addQuadCurve(to: CGPoint(x: cx + headW * 0.14, y: mouthY),
                               control: CGPoint(x: cx, y: mouthY + headH * 0.11))
            ctx.stroke(mouth, with: .color(ink), style: StrokeStyle(lineWidth: lw * 1.05, lineCap: .round))
        }

        // 胡茬 / 络腮胡
        if face.stubble {
            for _ in 0..<46 {
                let a = rng.next() * Double.pi
                let px = cx + cos(a) * headW * (0.20 + 0.20 * rng.next())
                let py = mouthY + headH * 0.05 + sin(a) * headH * 0.15
                if py < bottom - headH * 0.03 {
                    ctx.fill(Path(ellipseIn: CGRect(x: px, y: py, width: 2.2, height: 2.2)),
                             with: .color(ink.opacity(0.5)))
                }
            }
        }
        // 脸颊小痣（张国荣）+ 橙耳钉
        if face.mole {
            ctx.fill(Path(ellipseIn: CGRect(x: cx + headW * 0.24, y: cy + headH * 0.14,
                                            width: headW * 0.035, height: headW * 0.035)),
                     with: .color(ink))
        }
        if face.earring {
            ctx.fill(Path(ellipseIn: CGRect(x: cx - headW * 0.515, y: cy + headH * 0.10,
                                            width: headW * 0.05, height: headW * 0.05)),
                     with: .color(orange))
        }
        // 腮红小斜线（橙）
        for side in [-1.0, 1.0] {
            for i in 0..<3 {
                var blush = Path()
                let bx = cx + CGFloat(side) * headW * 0.33 + CGFloat(i) * headW * 0.035 * CGFloat(side)
                blush.move(to: CGPoint(x: bx, y: cy + headH * 0.20))
                blush.addLine(to: CGPoint(x: bx + headW * 0.028 * CGFloat(side), y: cy + headH * 0.24))
                ctx.stroke(blush, with: .color(orange.opacity(0.75)),
                           style: StrokeStyle(lineWidth: lw * 0.7, lineCap: .round))
            }
        }
    }

    // MARK: - 发型（大块纯黑，保留歌手特征）

    private func drawHair(_ ctx: GraphicsContext, cx: CGFloat, cy: CGFloat,
                          headW: CGFloat, headH: CGFloat, lw: CGFloat) {
        let ink = Theme.ink
        let top = cy - headH / 2
        var hair = Path()
        switch face.hair {
        case .spiky:      // 陈奕迅短刺头 / 张杰
            hair.move(to: CGPoint(x: cx - headW * 0.50, y: cy - headH * 0.10))
            let spikes = 9
            for i in 0...spikes {
                let t = Double(i) / Double(spikes)
                let x = cx - headW * 0.50 + headW * CGFloat(t)
                let peak = top - headH * (0.10 + 0.10 * sin(t * Double.pi))
                hair.addLine(to: CGPoint(x: x, y: peak))
                if i < spikes {
                    hair.addLine(to: CGPoint(x: x + headW / CGFloat(spikes) / 2,
                                             y: top - headH * 0.02))
                }
            }
            hair.addLine(to: CGPoint(x: cx + headW * 0.50, y: cy - headH * 0.10))
            hair.addQuadCurve(to: CGPoint(x: cx - headW * 0.50, y: cy - headH * 0.10),
                              control: CGPoint(x: cx, y: cy - headH * 0.30))
        case .slickBack:  // 张学友大背头侧分露高额头
            hair.move(to: CGPoint(x: cx - headW * 0.50, y: cy - headH * 0.06))
            hair.addQuadCurve(to: CGPoint(x: cx + headW * 0.48, y: top - headH * 0.16),
                              control: CGPoint(x: cx - headW * 0.30, y: top - headH * 0.30))
            hair.addQuadCurve(to: CGPoint(x: cx + headW * 0.50, y: cy - headH * 0.06),
                              control: CGPoint(x: cx + headW * 0.55, y: top + headH * 0.02))
            hair.addQuadCurve(to: CGPoint(x: cx - headW * 0.50, y: cy - headH * 0.06),
                              control: CGPoint(x: cx + headW * 0.05, y: cy - headH * 0.34))
            ctx.fill(hair, with: .color(ink))
            // 侧分白线
            var part = Path()
            part.move(to: CGPoint(x: cx - headW * 0.16, y: top - headH * 0.10))
            part.addQuadCurve(to: CGPoint(x: cx - headW * 0.30, y: cy - headH * 0.22),
                              control: CGPoint(x: cx - headW * 0.28, y: top - headH * 0.02))
            ctx.stroke(part, with: .color(Theme.paper), lineWidth: lw * 1.1)
            return
        case .wavyMiddle: // 张国荣蓬松中分波浪
            hair.move(to: CGPoint(x: cx - headW * 0.56, y: cy + headH * 0.16))
            for i in 0..<6 {
                let t = Double(i) / 6
                let x0 = cx - headW * 0.56 + headW * 1.12 * CGFloat(t)
                hair.addQuadCurve(to: CGPoint(x: x0 + headW * 0.19, y: top - headH * (0.06 + 0.10 * sin(t * Double.pi))),
                                  control: CGPoint(x: x0 + headW * 0.09, y: top - headH * (0.20 + 0.08 * sin(t * Double.pi))))
            }
            hair.addLine(to: CGPoint(x: cx + headW * 0.56, y: cy + headH * 0.16))
            hair.addQuadCurve(to: CGPoint(x: cx, y: cy - headH * 0.20),
                              control: CGPoint(x: cx + headW * 0.30, y: cy - headH * 0.02))
            hair.addQuadCurve(to: CGPoint(x: cx - headW * 0.56, y: cy + headH * 0.16),
                              control: CGPoint(x: cx - headW * 0.30, y: cy - headH * 0.02))
        case .curlyPuff:  // 汤令山卷发蓬头
            let bumps = 11
            for i in 0...bumps {
                let t = Double(i) / Double(bumps)
                let angle = Double.pi * (1 - t)
                let bx = cx + cos(angle) * headW * 0.50
                let by = cy - headH * 0.14 - sin(angle) * headH * 0.42
                let br = headW * (0.13 + 0.05 * sin(t * Double.pi))
                ctx.fill(Path(ellipseIn: CGRect(x: bx - br, y: by - br, width: br * 2, height: br * 2)),
                         with: .color(ink))
            }
            hair.move(to: CGPoint(x: cx - headW * 0.50, y: cy - headH * 0.08))
            hair.addQuadCurve(to: CGPoint(x: cx + headW * 0.50, y: cy - headH * 0.08),
                              control: CGPoint(x: cx, y: top - headH * 0.34))
            hair.addQuadCurve(to: CGPoint(x: cx - headW * 0.50, y: cy - headH * 0.08),
                              control: CGPoint(x: cx, y: cy - headH * 0.26))
        case .sideFringe: // 薛之谦斜刘海 / 周兴哲
            hair.move(to: CGPoint(x: cx - headW * 0.52, y: cy + headH * 0.02))
            hair.addQuadCurve(to: CGPoint(x: cx + headW * 0.52, y: cy - headH * 0.14),
                              control: CGPoint(x: cx, y: top - headH * 0.30))
            hair.addLine(to: CGPoint(x: cx + headW * 0.52, y: cy + headH * 0.04))
            hair.addQuadCurve(to: CGPoint(x: cx - headW * 0.10, y: cy - headH * 0.16),
                              control: CGPoint(x: cx + headW * 0.28, y: cy - headH * 0.02))
            hair.addQuadCurve(to: CGPoint(x: cx - headW * 0.52, y: cy + headH * 0.02),
                              control: CGPoint(x: cx - headW * 0.36, y: cy - headH * 0.10))
        case .neatShort:  // 郑中基 / 李荣浩整齐短发
            hair.move(to: CGPoint(x: cx - headW * 0.51, y: cy - headH * 0.04))
            hair.addQuadCurve(to: CGPoint(x: cx + headW * 0.51, y: cy - headH * 0.04),
                              control: CGPoint(x: cx, y: top - headH * 0.26))
            hair.addQuadCurve(to: CGPoint(x: cx - headW * 0.51, y: cy - headH * 0.04),
                              control: CGPoint(x: cx, y: cy - headH * 0.24))
        case .buzzCap:    // 丁世光寸头
            hair.move(to: CGPoint(x: cx - headW * 0.50, y: cy - headH * 0.12))
            hair.addQuadCurve(to: CGPoint(x: cx + headW * 0.50, y: cy - headH * 0.12),
                              control: CGPoint(x: cx, y: top - headH * 0.14))
            hair.addQuadCurve(to: CGPoint(x: cx - headW * 0.50, y: cy - headH * 0.12),
                              control: CGPoint(x: cx, y: cy - headH * 0.26))
        }
        ctx.fill(hair, with: .color(ink))

        // 圣诞帽（道具命中时）
        if prop == .santaHat {
            var hat = Path()
            hat.move(to: CGPoint(x: cx - headW * 0.34, y: top - headH * 0.06))
            hat.addQuadCurve(to: CGPoint(x: cx + headW * 0.42, y: top - headH * 0.30),
                             control: CGPoint(x: cx + headW * 0.05, y: top - headH * 0.42))
            hat.addLine(to: CGPoint(x: cx + headW * 0.30, y: top - headH * 0.02))
            hat.closeSubpath()
            ctx.fill(hat, with: .color(Theme.orange))
            ctx.fill(Path(ellipseIn: CGRect(x: cx + headW * 0.38, y: top - headH * 0.36,
                                            width: headW * 0.13, height: headW * 0.13)),
                     with: .color(Theme.paper))
            ctx.stroke(Path(ellipseIn: CGRect(x: cx + headW * 0.38, y: top - headH * 0.36,
                                              width: headW * 0.13, height: headW * 0.13)),
                       with: .color(ink), lineWidth: lw * 0.8)
        }
        // 礼帽（绅士姿势）
        if pose == 4 {
            let brimY = top - headH * 0.10
            ctx.fill(Path(roundedRect: CGRect(x: cx - headW * 0.34, y: brimY - headH * 0.30,
                                              width: headW * 0.68, height: headH * 0.30),
                          cornerRadius: headW * 0.06), with: .color(ink))
            ctx.fill(Path(ellipseIn: CGRect(x: cx - headW * 0.55, y: brimY - headH * 0.045,
                                            width: headW * 1.10, height: headH * 0.09)),
                     with: .color(ink))
            ctx.fill(Path(CGRect(x: cx - headW * 0.34, y: brimY - headH * 0.10,
                                 width: headW * 0.68, height: headH * 0.07)),
                     with: .color(Theme.orange))
        }
    }

    // MARK: - 身体 / 服装池

    private func drawBody(_ ctx: GraphicsContext, _ size: CGSize, cx: CGFloat,
                          headCY: CGFloat, headW: CGFloat, headH: CGFloat) {
        let ink = Theme.ink, orange = Theme.orange
        let lw = max(2.2, size.width * 0.014)
        let neckY = headCY + headH * 0.46
        let shoulderY = neckY + headH * 0.16
        let bottomY = size.height * 0.925
        let bodyW = headW * 1.28

        var body = Path()
        body.move(to: CGPoint(x: cx - bodyW / 2, y: bottomY))
        body.addQuadCurve(to: CGPoint(x: cx - headW * 0.20, y: shoulderY),
                          control: CGPoint(x: cx - bodyW * 0.52, y: shoulderY + headH * 0.10))
        body.addLine(to: CGPoint(x: cx + headW * 0.20, y: shoulderY))
        body.addQuadCurve(to: CGPoint(x: cx + bodyW / 2, y: bottomY),
                          control: CGPoint(x: cx + bodyW * 0.52, y: shoulderY + headH * 0.10))
        body.closeSubpath()

        switch outfit {
        case 0: // 西装橙领带
            ctx.fill(body, with: .color(ink))
            var shirt = Path()
            shirt.move(to: CGPoint(x: cx - headW * 0.20, y: shoulderY))
            shirt.addLine(to: CGPoint(x: cx + headW * 0.20, y: shoulderY))
            shirt.addLine(to: CGPoint(x: cx, y: shoulderY + headH * 0.52))
            shirt.closeSubpath()
            ctx.fill(shirt, with: .color(Theme.paper))
            var tie = Path()
            tie.move(to: CGPoint(x: cx - headW * 0.055, y: shoulderY + headH * 0.04))
            tie.addLine(to: CGPoint(x: cx + headW * 0.055, y: shoulderY + headH * 0.04))
            tie.addLine(to: CGPoint(x: cx + headW * 0.035, y: shoulderY + headH * 0.42))
            tie.addLine(to: CGPoint(x: cx, y: shoulderY + headH * 0.52))
            tie.addLine(to: CGPoint(x: cx - headW * 0.035, y: shoulderY + headH * 0.42))
            tie.closeSubpath()
            ctx.fill(tie, with: .color(orange))
        case 1: // 黑高领
            ctx.fill(body, with: .color(ink))
            ctx.fill(Path(roundedRect: CGRect(x: cx - headW * 0.19, y: neckY - headH * 0.02,
                                              width: headW * 0.38, height: headH * 0.20),
                          cornerRadius: headW * 0.05), with: .color(ink))
        case 2: // 白衬衫 + 橙纽扣
            ctx.fill(body, with: .color(Theme.paper))
            ctx.stroke(body, with: .color(ink), lineWidth: lw)
            var collar = Path()
            collar.move(to: CGPoint(x: cx - headW * 0.20, y: shoulderY))
            collar.addLine(to: CGPoint(x: cx, y: shoulderY + headH * 0.20))
            collar.addLine(to: CGPoint(x: cx + headW * 0.20, y: shoulderY))
            ctx.stroke(collar, with: .color(ink), style: StrokeStyle(lineWidth: lw, lineJoin: .round))
            for i in 0..<3 {
                ctx.fill(Path(ellipseIn: CGRect(x: cx - headW * 0.028,
                                                y: shoulderY + headH * (0.30 + 0.18 * Double(i)),
                                                width: headW * 0.056, height: headW * 0.056)),
                         with: .color(orange))
            }
        case 3: // 舞台服白滚边
            ctx.fill(body, with: .color(ink))
            for side in [-1.0, 1.0] {
                var trim = Path()
                trim.move(to: CGPoint(x: cx + CGFloat(side) * headW * 0.20, y: shoulderY))
                trim.addQuadCurve(to: CGPoint(x: cx + CGFloat(side) * bodyW * 0.30, y: bottomY),
                                  control: CGPoint(x: cx + CGFloat(side) * bodyW * 0.34, y: shoulderY + headH * 0.5))
                ctx.stroke(trim, with: .color(Theme.paper), lineWidth: lw * 1.2)
            }
            drawStar(ctx, at: CGPoint(x: cx, y: shoulderY + headH * 0.34), r: headW * 0.07, color: orange)
        case 4: // 连帽衫
            ctx.fill(body, with: .color(Theme.paper))
            ctx.stroke(body, with: .color(ink), lineWidth: lw)
            var hood = Path()
            hood.addArc(center: CGPoint(x: cx, y: shoulderY + headH * 0.04), radius: headW * 0.30,
                        startAngle: .degrees(15), endAngle: .degrees(165), clockwise: false)
            ctx.stroke(hood, with: .color(ink), lineWidth: lw * 1.3)
            for side in [-1.0, 1.0] {
                var string = Path()
                string.move(to: CGPoint(x: cx + CGFloat(side) * headW * 0.10, y: shoulderY + headH * 0.16))
                string.addLine(to: CGPoint(x: cx + CGFloat(side) * headW * 0.13, y: shoulderY + headH * 0.40))
                ctx.stroke(string, with: .color(orange), style: StrokeStyle(lineWidth: lw, lineCap: .round))
            }
            ctx.stroke(Path(roundedRect: CGRect(x: cx - bodyW * 0.26, y: bottomY - headH * 0.34,
                                                width: bodyW * 0.52, height: headH * 0.26),
                            cornerRadius: headW * 0.05),
                       with: .color(ink.opacity(0.7)), lineWidth: lw * 0.8)
        default: // 条纹毛衣
            ctx.fill(body, with: .color(Theme.paper))
            ctx.stroke(body, with: .color(ink), lineWidth: lw)
            var clip = ctx
            clip.clip(to: body)
            for i in 0..<4 {
                let sy = shoulderY + headH * (0.22 + 0.20 * Double(i))
                clip.fill(Path(CGRect(x: cx - bodyW / 2, y: sy, width: bodyW, height: headH * 0.09)),
                          with: .color(i % 2 == 0 ? ink : orange))
            }
        }
    }

    // MARK: - 姿势池：手臂 + 手持道具

    private func drawArmsAndProp(_ ctx: GraphicsContext, _ size: CGSize, cx: CGFloat,
                                 headCY: CGFloat, headW: CGFloat, headH: CGFloat) {
        let ink = Theme.ink, orange = Theme.orange
        let lw = max(2.4, size.width * 0.016)
        let shoulderY = headCY + headH * 0.62
        let darkOutfit = (outfit == 0 || outfit == 1 || outfit == 3)
        let armColor = darkOutfit ? ink : Theme.paper

        func arm(from: CGPoint, elbow: CGPoint, hand: CGPoint) {
            var p = Path()
            p.move(to: from)
            p.addQuadCurve(to: hand, control: elbow)
            ctx.stroke(p, with: .color(armColor),
                       style: StrokeStyle(lineWidth: headW * 0.17, lineCap: .round))
            ctx.stroke(p, with: .color(ink),
                       style: StrokeStyle(lineWidth: lw * 0.7, lineCap: .round))
            // 手
            ctx.fill(Path(ellipseIn: CGRect(x: hand.x - headW * 0.075, y: hand.y - headW * 0.075,
                                            width: headW * 0.15, height: headW * 0.15)),
                     with: .color(Theme.paper))
            ctx.stroke(Path(ellipseIn: CGRect(x: hand.x - headW * 0.075, y: hand.y - headW * 0.075,
                                              width: headW * 0.15, height: headW * 0.15)),
                       with: .color(ink), lineWidth: lw * 0.8)
        }
        func mic(at hand: CGPoint, angle: Double) {
            var g = ctx
            g.translateBy(x: hand.x, y: hand.y)
            g.rotate(by: .degrees(angle))
            var stick = Path()
            stick.move(to: CGPoint(x: 0, y: headW * 0.16))
            stick.addLine(to: CGPoint(x: 0, y: -headW * 0.20))
            g.stroke(stick, with: .color(ink),
                     style: StrokeStyle(lineWidth: headW * 0.055, lineCap: .round))
            g.fill(Path(ellipseIn: CGRect(x: -headW * 0.11, y: -headW * 0.42,
                                          width: headW * 0.22, height: headW * 0.24)),
                   with: .color(ink))
            g.stroke(Path(ellipseIn: CGRect(x: -headW * 0.11, y: -headW * 0.42,
                                            width: headW * 0.22, height: headW * 0.24)),
                     with: .color(orange), lineWidth: lw * 0.8)
        }

        let leftShoulder = CGPoint(x: cx - headW * 0.55, y: shoulderY)
        let rightShoulder = CGPoint(x: cx + headW * 0.55, y: shoulderY)

        switch pose {
        case 0: // 举麦侧唱
            let hand = CGPoint(x: cx + headW * 0.52, y: headCY + headH * 0.30)
            arm(from: rightShoulder, elbow: CGPoint(x: cx + headW * 0.85, y: shoulderY + headH * 0.2), hand: hand)
            mic(at: hand, angle: -28)
            arm(from: leftShoulder, elbow: CGPoint(x: cx - headW * 0.85, y: shoulderY + headH * 0.35),
                hand: CGPoint(x: cx - headW * 0.62, y: shoulderY + headH * 0.62))
        case 1: // 正面捧物
            arm(from: leftShoulder, elbow: CGPoint(x: cx - headW * 0.80, y: shoulderY + headH * 0.45),
                hand: CGPoint(x: cx - headW * 0.20, y: shoulderY + headH * 0.58))
            arm(from: rightShoulder, elbow: CGPoint(x: cx + headW * 0.80, y: shoulderY + headH * 0.45),
                hand: CGPoint(x: cx + headW * 0.20, y: shoulderY + headH * 0.58))
        case 2: // 回眸挥手
            let hand = CGPoint(x: cx + headW * 0.88, y: headCY - headH * 0.28)
            arm(from: rightShoulder, elbow: CGPoint(x: cx + headW * 0.92, y: shoulderY - headH * 0.1), hand: hand)
            for i in -1...1 {
                var finger = Path()
                finger.move(to: hand)
                finger.addLine(to: CGPoint(x: hand.x + CGFloat(i) * headW * 0.07, y: hand.y - headW * 0.16))
                ctx.stroke(finger, with: .color(ink), style: StrokeStyle(lineWidth: lw * 0.8, lineCap: .round))
            }
            arm(from: leftShoulder, elbow: CGPoint(x: cx - headW * 0.85, y: shoulderY + headH * 0.35),
                hand: CGPoint(x: cx - headW * 0.60, y: shoulderY + headH * 0.60))
        case 3: // 坐姿托腮
            arm(from: rightShoulder, elbow: CGPoint(x: cx + headW * 0.82, y: shoulderY + headH * 0.30),
                hand: CGPoint(x: cx + headW * 0.40, y: headCY + headH * 0.34))
            arm(from: leftShoulder, elbow: CGPoint(x: cx - headW * 0.85, y: shoulderY + headH * 0.40),
                hand: CGPoint(x: cx - headW * 0.55, y: shoulderY + headH * 0.66))
        case 4: // 站姿扶帽
            arm(from: rightShoulder, elbow: CGPoint(x: cx + headW * 0.95, y: headCY - headH * 0.05),
                hand: CGPoint(x: cx + headW * 0.42, y: headCY - headH * 0.62))
            arm(from: leftShoulder, elbow: CGPoint(x: cx - headW * 0.85, y: shoulderY + headH * 0.35),
                hand: CGPoint(x: cx - headW * 0.58, y: shoulderY + headH * 0.62))
        case 5: // 抱吉他
            drawGuitar(ctx, cx: cx, cy: shoulderY + headH * 0.52, headW: headW)
            arm(from: leftShoulder, elbow: CGPoint(x: cx - headW * 0.85, y: shoulderY + headH * 0.30),
                hand: CGPoint(x: cx - headW * 0.72, y: shoulderY + headH * 0.28))
            arm(from: rightShoulder, elbow: CGPoint(x: cx + headW * 0.85, y: shoulderY + headH * 0.45),
                hand: CGPoint(x: cx + headW * 0.18, y: shoulderY + headH * 0.55))
        case 6: // 双手比心
            arm(from: leftShoulder, elbow: CGPoint(x: cx - headW * 0.80, y: shoulderY + headH * 0.30),
                hand: CGPoint(x: cx - headW * 0.16, y: shoulderY + headH * 0.30))
            arm(from: rightShoulder, elbow: CGPoint(x: cx + headW * 0.80, y: shoulderY + headH * 0.30),
                hand: CGPoint(x: cx + headW * 0.16, y: shoulderY + headH * 0.30))
            drawHeart(ctx, at: CGPoint(x: cx, y: shoulderY + headH * 0.26), r: headW * 0.16, color: orange)
        case 7: // 指星
            let hand = CGPoint(x: cx + headW * 0.80, y: headCY - headH * 0.42)
            arm(from: rightShoulder, elbow: CGPoint(x: cx + headW * 0.90, y: shoulderY - headH * 0.15), hand: hand)
            drawStar(ctx, at: CGPoint(x: hand.x + headW * 0.16, y: hand.y - headW * 0.20),
                     r: headW * 0.13, color: orange)
            arm(from: leftShoulder, elbow: CGPoint(x: cx - headW * 0.85, y: shoulderY + headH * 0.35),
                hand: CGPoint(x: cx - headW * 0.60, y: shoulderY + headH * 0.60))
        case 8: // 抱臂
            arm(from: leftShoulder, elbow: CGPoint(x: cx - headW * 0.78, y: shoulderY + headH * 0.42),
                hand: CGPoint(x: cx + headW * 0.34, y: shoulderY + headH * 0.40))
            arm(from: rightShoulder, elbow: CGPoint(x: cx + headW * 0.78, y: shoulderY + headH * 0.52),
                hand: CGPoint(x: cx - headW * 0.34, y: shoulderY + headH * 0.52))
        default: // 弹钢琴/看报：双手前伸
            arm(from: leftShoulder, elbow: CGPoint(x: cx - headW * 0.80, y: shoulderY + headH * 0.40),
                hand: CGPoint(x: cx - headW * 0.42, y: shoulderY + headH * 0.66))
            arm(from: rightShoulder, elbow: CGPoint(x: cx + headW * 0.80, y: shoulderY + headH * 0.40),
                hand: CGPoint(x: cx + headW * 0.42, y: shoulderY + headH * 0.66))
            // 琴键条
            let keysY = shoulderY + headH * 0.72
            ctx.fill(Path(roundedRect: CGRect(x: cx - headW * 0.72, y: keysY,
                                              width: headW * 1.44, height: headH * 0.16),
                          cornerRadius: headW * 0.03), with: .color(Theme.paper))
            ctx.stroke(Path(roundedRect: CGRect(x: cx - headW * 0.72, y: keysY,
                                                width: headW * 1.44, height: headH * 0.16),
                            cornerRadius: headW * 0.03), with: .color(ink), lineWidth: lw * 0.8)
            for i in 0..<9 {
                let kx = cx - headW * 0.64 + CGFloat(i) * headW * 0.16
                ctx.fill(Path(CGRect(x: kx, y: keysY, width: headW * 0.07, height: headH * 0.09)),
                         with: .color(ink))
            }
        }
    }

    private func drawGuitar(_ ctx: GraphicsContext, cx: CGFloat, cy: CGFloat, headW: CGFloat) {
        let ink = Theme.ink
        var g = ctx
        g.translateBy(x: cx, y: cy)
        g.rotate(by: .degrees(-24))
        // 琴身（双圆）
        g.fill(Path(ellipseIn: CGRect(x: -headW * 0.42, y: -headW * 0.30,
                                      width: headW * 0.84, height: headW * 0.72)),
               with: .color(Theme.paper))
        g.stroke(Path(ellipseIn: CGRect(x: -headW * 0.42, y: -headW * 0.30,
                                        width: headW * 0.84, height: headW * 0.72)),
                 with: .color(ink), lineWidth: headW * 0.035)
        g.fill(Path(ellipseIn: CGRect(x: -headW * 0.14, y: -headW * 0.14,
                                      width: headW * 0.28, height: headW * 0.28)),
               with: .color(ink))
        // 琴颈
        var neck = Path()
        neck.move(to: CGPoint(x: -headW * 0.30, y: -headW * 0.18))
        neck.addLine(to: CGPoint(x: -headW * 1.05, y: -headW * 0.62))
        g.stroke(neck, with: .color(ink), style: StrokeStyle(lineWidth: headW * 0.11, lineCap: .round))
        g.fill(Path(ellipseIn: CGRect(x: -headW * 1.16, y: -headW * 0.74,
                                      width: headW * 0.20, height: headW * 0.20)),
               with: .color(Theme.orange))
    }

    // MARK: - 道具池

    private func drawProp(_ ctx: GraphicsContext, _ size: CGSize, center: CGPoint,
                          headW: CGFloat, behind: Bool, rng: SeededRNG) {
        let ink = Theme.ink, orange = Theme.orange
        let w = size.width
        let side: CGFloat = layout == 0 ? 1 : -1   // 道具放人物对侧留白
        let px = center.x + side * headW * 1.05
        switch prop {
        case .volumeBars where behind:
            for i in 0..<5 {
                let bh = headW * (0.25 + 0.16 * Double(i))
                let bx = center.x - side * headW * (0.95 + 0.17 * Double(i))
                ctx.fill(Path(roundedRect: CGRect(x: bx - headW * 0.055,
                                                  y: center.y + headW * 0.55 - bh,
                                                  width: headW * 0.11, height: bh),
                              cornerRadius: headW * 0.03),
                         with: .color(i >= 3 ? orange : ink))
            }
        case .moon where behind:
            var crescent = Path()
            let mr = headW * 0.34
            crescent.addArc(center: CGPoint(x: px, y: center.y - headW * 0.55), radius: mr,
                            startAngle: .degrees(-75), endAngle: .degrees(75), clockwise: false)
            crescent.addArc(center: CGPoint(x: px + mr * 0.55, y: center.y - headW * 0.55), radius: mr * 0.82,
                            startAngle: .degrees(60), endAngle: .degrees(-60), clockwise: true)
            crescent.closeSubpath()
            ctx.fill(crescent, with: .color(orange))
        case .sun where behind:
            let sr = headW * 0.26
            let sc = CGPoint(x: px, y: center.y - headW * 0.55)
            for i in 0..<8 {
                let a = Double(i) / 8 * 2 * Double.pi
                var ray = Path()
                ray.move(to: CGPoint(x: sc.x + cos(a) * sr * 1.35, y: sc.y + sin(a) * sr * 1.35))
                ray.addLine(to: CGPoint(x: sc.x + cos(a) * sr * 1.75, y: sc.y + sin(a) * sr * 1.75))
                ctx.stroke(ray, with: .color(orange),
                           style: StrokeStyle(lineWidth: w * 0.016, lineCap: .round))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: sc.x - sr, y: sc.y - sr, width: sr * 2, height: sr * 2)),
                     with: .color(orange))
        case .lightning where behind:
            var bolt = Path()
            let bx = px, by = center.y - headW * 0.95
            bolt.move(to: CGPoint(x: bx + headW * 0.10, y: by))
            bolt.addLine(to: CGPoint(x: bx - headW * 0.14, y: by + headW * 0.42))
            bolt.addLine(to: CGPoint(x: bx + headW * 0.02, y: by + headW * 0.42))
            bolt.addLine(to: CGPoint(x: bx - headW * 0.10, y: by + headW * 0.82))
            bolt.addLine(to: CGPoint(x: bx + headW * 0.22, y: by + headW * 0.34))
            bolt.addLine(to: CGPoint(x: bx + headW * 0.05, y: by + headW * 0.34))
            bolt.closeSubpath()
            ctx.fill(bolt, with: .color(orange))
        case .vinyl where behind:
            let r = headW * 0.42
            let vc = CGPoint(x: px, y: center.y + headW * 0.35)
            ctx.fill(Path(ellipseIn: CGRect(x: vc.x - r, y: vc.y - r, width: r * 2, height: r * 2)),
                     with: .color(ink))
            ctx.fill(Path(ellipseIn: CGRect(x: vc.x - r * 0.34, y: vc.y - r * 0.34,
                                            width: r * 0.68, height: r * 0.68)),
                     with: .color(orange))
            ctx.fill(Path(ellipseIn: CGRect(x: vc.x - 3, y: vc.y - 3, width: 6, height: 6)),
                     with: .color(Theme.paper))
        case .grapes where !behind:
            // 双手捧橙葡萄（姿势 1 时居中，其余偏侧）
            let gc = pose == 1
                ? CGPoint(x: center.x, y: center.y + headW * 1.02)
                : CGPoint(x: px * 0.55 + center.x * 0.45, y: center.y + headW * 0.95)
            let rows = [3, 4, 3, 2, 1]
            for (row, count) in rows.enumerated() {
                for i in 0..<count {
                    let gx = gc.x + (CGFloat(i) - CGFloat(count - 1) / 2) * headW * 0.17
                    let gy = gc.y + CGFloat(row) * headW * 0.15
                    let gr = headW * 0.095
                    ctx.fill(Path(ellipseIn: CGRect(x: gx - gr, y: gy - gr, width: gr * 2, height: gr * 2)),
                             with: .color(orange))
                    ctx.stroke(Path(ellipseIn: CGRect(x: gx - gr, y: gy - gr, width: gr * 2, height: gr * 2)),
                               with: .color(ink), lineWidth: w * 0.008)
                }
            }
            var vine = Path()
            vine.move(to: CGPoint(x: gc.x, y: gc.y - headW * 0.10))
            vine.addQuadCurve(to: CGPoint(x: gc.x + headW * 0.22, y: gc.y - headW * 0.28),
                              control: CGPoint(x: gc.x + headW * 0.05, y: gc.y - headW * 0.30))
            ctx.stroke(vine, with: .color(ink), style: StrokeStyle(lineWidth: w * 0.012, lineCap: .round))
        case .rose where !behind:
            let rc = CGPoint(x: px * 0.6 + center.x * 0.4, y: center.y + headW * 0.85)
            var stem = Path()
            stem.move(to: CGPoint(x: rc.x, y: rc.y + headW * 0.42))
            stem.addQuadCurve(to: rc, control: CGPoint(x: rc.x + headW * 0.10, y: rc.y + headW * 0.22))
            ctx.stroke(stem, with: .color(ink), style: StrokeStyle(lineWidth: w * 0.013, lineCap: .round))
            for i in 0..<3 {
                let rr = headW * (0.16 - 0.04 * Double(i))
                ctx.stroke(Path(ellipseIn: CGRect(x: rc.x - rr, y: rc.y - rr, width: rr * 2, height: rr * 2)),
                           with: .color(orange), lineWidth: w * 0.016)
            }
            ctx.fill(Path(ellipseIn: CGRect(x: rc.x - headW * 0.035, y: rc.y - headW * 0.035,
                                            width: headW * 0.07, height: headW * 0.07)),
                     with: .color(orange))
        case .tear where !behind:
            var tear = Path()
            let tc = CGPoint(x: center.x + headW * 0.34, y: center.y + headW * 0.30)
            tear.move(to: CGPoint(x: tc.x, y: tc.y - headW * 0.16))
            tear.addQuadCurve(to: CGPoint(x: tc.x + headW * 0.09, y: tc.y + headW * 0.08),
                              control: CGPoint(x: tc.x + headW * 0.11, y: tc.y - headW * 0.02))
            tear.addQuadCurve(to: CGPoint(x: tc.x - headW * 0.09, y: tc.y + headW * 0.08),
                              control: CGPoint(x: tc.x, y: tc.y + headW * 0.17))
            tear.addQuadCurve(to: CGPoint(x: tc.x, y: tc.y - headW * 0.16),
                              control: CGPoint(x: tc.x - headW * 0.11, y: tc.y - headW * 0.02))
            ctx.fill(tear, with: .color(orange))
        case .note where !behind:
            drawNote(ctx, at: CGPoint(x: px - headW * 0.1, y: center.y - headW * 0.35),
                     scale: w * 0.0011, color: orange)
            drawNote(ctx, at: CGPoint(x: px + side * headW * 0.28, y: center.y + headW * 0.05),
                     scale: w * 0.0008, color: ink)
        case .star where !behind:
            drawStar(ctx, at: CGPoint(x: px, y: center.y - headW * 0.55), r: headW * 0.20, color: orange)
            drawStar(ctx, at: CGPoint(x: px + side * headW * 0.35, y: center.y - headW * 0.15),
                     r: headW * 0.11, color: ink.opacity(0.8))
        case .heart where !behind:
            drawHeart(ctx, at: CGPoint(x: px, y: center.y - headW * 0.45), r: headW * 0.20, color: orange)
        case .flower where !behind:
            let fc = CGPoint(x: px, y: center.y + headW * 0.55)
            for i in 0..<5 {
                let a = Double(i) / 5 * 2 * Double.pi - Double.pi / 2
                let petal = CGPoint(x: fc.x + cos(a) * headW * 0.14, y: fc.y + sin(a) * headW * 0.14)
                ctx.fill(Path(ellipseIn: CGRect(x: petal.x - headW * 0.11, y: petal.y - headW * 0.11,
                                                width: headW * 0.22, height: headW * 0.22)),
                         with: .color(orange.opacity(0.9)))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: fc.x - headW * 0.08, y: fc.y - headW * 0.08,
                                            width: headW * 0.16, height: headW * 0.16)),
                     with: .color(ink))
        default:
            break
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

// MARK: - 歌手特征参数（按真实写真，不共用一张脸）

private struct FaceSpec {
    enum Hair { case spiky, slickBack, wavyMiddle, curlyPuff, sideFringe, neatShort, buzzCap }
    enum Eye { case round, phoenix, narrow }
    enum Mouth { case toothy, smile, thin, defined }
    enum Glasses { case none, round, square }

    let englishName: String
    let faceWidth: CGFloat     // 脸宽系数
    let faceHeight: CGFloat    // 脸长 / 脸宽
    let chinWidth: CGFloat     // 下巴宽（尖/圆）
    let hair: Hair
    let eyeStyle: Eye
    let browWeight: CGFloat
    let browArch: CGFloat
    let browLift: CGFloat
    let noseWidth: CGFloat
    let mouthStyle: Mouth
    let glasses: Glasses
    let protrudingEars: Bool
    let stubble: Bool
    let nasolabial: Bool
    let mole: Bool
    let earring: Bool

    static func forSinger(_ singer: Singer) -> FaceSpec {
        switch singer {
        case .eason:   // 陈奕迅：圆润宽脸肉脸颊、短刺头、浓眉小眼、宽鼻、露齿笑、胡茬、招风耳
            return FaceSpec(englishName: "EASON CHAN", faceWidth: 1.08, faceHeight: 1.02, chinWidth: 0.62,
                            hair: .spiky, eyeStyle: .round, browWeight: 1.5, browArch: 0.02, browLift: 0,
                            noseWidth: 0.085, mouthStyle: .toothy, glasses: .none,
                            protrudingEars: true, stubble: true, nasolabial: false, mole: false, earring: false)
        case .jacky:   // 张学友：长脸高颧骨长下巴、大背头侧分高额头、深眼窝浓眉、大鼻子、法令纹
            return FaceSpec(englishName: "JACKY CHEUNG", faceWidth: 0.92, faceHeight: 1.22, chinWidth: 0.44,
                            hair: .slickBack, eyeStyle: .round, browWeight: 1.45, browArch: 0.03, browLift: 0.01,
                            noseWidth: 0.10, mouthStyle: .smile, glasses: .none,
                            protrudingEars: false, stubble: false, nasolabial: true, mole: false, earring: false)
        case .ronald:  // 郑中基：圆脸、整齐短发、小眼、温和笑
            return FaceSpec(englishName: "RONALD CHENG", faceWidth: 1.02, faceHeight: 1.06, chinWidth: 0.56,
                            hair: .neatShort, eyeStyle: .narrow, browWeight: 1.1, browArch: 0.02, browLift: 0,
                            noseWidth: 0.07, mouthStyle: .smile, glasses: .none,
                            protrudingEars: false, stubble: false, nasolabial: false, mole: false, earring: false)
        case .leslie:  // 张国荣：鹅蛋脸、蓬松中分波浪、柳叶眉、丹凤眼、挺鼻、唇形分明、小痣、橙耳钉
            return FaceSpec(englishName: "LESLIE CHEUNG", faceWidth: 0.94, faceHeight: 1.14, chinWidth: 0.40,
                            hair: .wavyMiddle, eyeStyle: .phoenix, browWeight: 0.95, browArch: 0.055, browLift: 0.015,
                            noseWidth: 0.062, mouthStyle: .defined, glasses: .none,
                            protrudingEars: false, stubble: false, nasolabial: false, mole: true, earring: true)
        case .gareth:  // 汤令山：圆脸、卷发蓬头、圆框眼镜、络腮胡茬
            return FaceSpec(englishName: "GARETH.T", faceWidth: 1.0, faceHeight: 1.04, chinWidth: 0.58,
                            hair: .curlyPuff, eyeStyle: .round, browWeight: 1.15, browArch: 0.025, browLift: 0,
                            noseWidth: 0.07, mouthStyle: .smile, glasses: .round,
                            protrudingEars: false, stubble: true, nasolabial: false, mole: false, earring: false)
        case .joker:   // 薛之谦：瘦长脸尖下巴、斜刘海、平直眉、薄唇
            return FaceSpec(englishName: "JOKER XUE", faceWidth: 0.88, faceHeight: 1.20, chinWidth: 0.34,
                            hair: .sideFringe, eyeStyle: .round, browWeight: 1.0, browArch: 0.005, browLift: 0,
                            noseWidth: 0.06, mouthStyle: .thin, glasses: .none,
                            protrudingEars: false, stubble: false, nasolabial: false, mole: false, earring: false)
        case .jason:   // 张杰：短刺头、浓眉、阳光露齿笑
            return FaceSpec(englishName: "JASON ZHANG", faceWidth: 0.97, faceHeight: 1.10, chinWidth: 0.48,
                            hair: .spiky, eyeStyle: .round, browWeight: 1.35, browArch: 0.03, browLift: 0,
                            noseWidth: 0.068, mouthStyle: .toothy, glasses: .none,
                            protrudingEars: false, stubble: false, nasolabial: false, mole: false, earring: false)
        case .dean:    // 丁世光：寸头、方框眼镜、胡茬
            return FaceSpec(englishName: "DEAN TING", faceWidth: 0.95, faceHeight: 1.12, chinWidth: 0.50,
                            hair: .buzzCap, eyeStyle: .round, browWeight: 1.2, browArch: 0.02, browLift: 0,
                            noseWidth: 0.07, mouthStyle: .smile, glasses: .square,
                            protrudingEars: false, stubble: true, nasolabial: false, mole: false, earring: false)
        case .ronghao: // 李荣浩：整齐短发、眯眯小眼、薄唇
            return FaceSpec(englishName: "LI RONGHAO", faceWidth: 0.94, faceHeight: 1.12, chinWidth: 0.46,
                            hair: .neatShort, eyeStyle: .narrow, browWeight: 1.05, browArch: 0.01, browLift: 0,
                            noseWidth: 0.065, mouthStyle: .thin, glasses: .none,
                            protrudingEars: false, stubble: false, nasolabial: false, mole: false, earring: false)
        case .eric:    // 周兴哲：少年感斜刘海、清秀圆眼、微笑
            return FaceSpec(englishName: "ERIC CHOU", faceWidth: 0.93, faceHeight: 1.13, chinWidth: 0.42,
                            hair: .sideFringe, eyeStyle: .round, browWeight: 1.0, browArch: 0.035, browLift: 0,
                            noseWidth: 0.058, mouthStyle: .smile, glasses: .none,
                            protrudingEars: false, stubble: false, nasolabial: false, mole: false, earring: false)
        }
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

final class SeededRNG {
    var state: UInt64
    init(seed: UInt64) { state = seed == 0 ? 1 : seed }
    func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double((state >> 33) & 0xFFFFFF) / Double(0xFFFFFF)
    }
}
