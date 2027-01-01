import SwiftUI

/// 原创涂鸦风封面：按专辑名种子生成太阳/山/海浪/星点，每张都不一样，不使用任何原图
struct DoodleCover: View {
    let title: String
    let year: Int
    var seedSalt: String = ""

    private var seed: Int {
        (seedSalt + title).unicodeScalars.reduce(7) { $0 &* 31 &+ Int($1.value) }
    }
    private var palette: [Color] {
        let sets: [[Color]] = [
            [Color(red: 0.98, green: 0.85, blue: 0.55), Theme.orange, Color(red: 0.25, green: 0.45, blue: 0.65)],
            [Color(red: 0.82, green: 0.90, blue: 0.78), Color(red: 0.35, green: 0.55, blue: 0.35), Theme.orange],
            [Color(red: 0.92, green: 0.80, blue: 0.82), Color(red: 0.65, green: 0.30, blue: 0.40), Theme.ink],
            [Color(red: 0.80, green: 0.85, blue: 0.95), Color(red: 0.30, green: 0.35, blue: 0.60), Theme.orange],
            [Color(red: 0.96, green: 0.90, blue: 0.75), Color(red: 0.55, green: 0.40, blue: 0.25), Color(red: 0.75, green: 0.35, blue: 0.20)],
        ]
        return sets[abs(seed) % sets.count]
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let colors = palette
            ZStack {
                colors[0]
                Canvas { ctx, size in
                    let rng = SeededRNG(seed: UInt64(abs(seed)) &+ 1)
                    // 太阳
                    let sunX = size.width * (0.25 + 0.5 * rng.next())
                    let sunY = size.height * (0.22 + 0.2 * rng.next())
                    let sunR = size.width * 0.16
                    ctx.fill(Path(ellipseIn: CGRect(x: sunX - sunR, y: sunY - sunR, width: sunR * 2, height: sunR * 2)),
                             with: .color(colors[1].opacity(0.9)))
                    // 太阳光芒（手绘短线）
                    for i in 0..<10 {
                        let a = Double(i) / 10 * 2 * Double.pi + rng.next() * 0.3
                        let r1 = sunR * 1.25, r2 = sunR * (1.55 + 0.3 * rng.next())
                        var p = Path()
                        p.move(to: CGPoint(x: sunX + cos(a) * r1, y: sunY + sin(a) * r1))
                        p.addLine(to: CGPoint(x: sunX + cos(a) * r2, y: sunY + sin(a) * r2))
                        ctx.stroke(p, with: .color(colors[1]), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    }
                    // 山峦
                    var hill = Path()
                    hill.move(to: CGPoint(x: 0, y: size.height))
                    var x: CGFloat = 0
                    while x < size.width {
                        let peakY = size.height * (0.55 + 0.25 * rng.next())
                        hill.addLine(to: CGPoint(x: x + size.width * 0.18, y: peakY))
                        hill.addLine(to: CGPoint(x: x + size.width * 0.36, y: size.height * 0.82))
                        x += size.width * 0.36
                    }
                    hill.addLine(to: CGPoint(x: size.width, y: size.height))
                    hill.closeSubpath()
                    ctx.fill(hill, with: .color(colors[2].opacity(0.75)))
                    // 海浪/草线
                    for row in 0..<3 {
                        var wave = Path()
                        let baseY = size.height * (0.86 + 0.05 * Double(row))
                        wave.move(to: CGPoint(x: 0, y: baseY))
                        var wx: CGFloat = 0
                        while wx < size.width {
                            wave.addQuadCurve(to: CGPoint(x: wx + size.width * 0.2, y: baseY),
                                              control: CGPoint(x: wx + size.width * 0.1, y: baseY - size.height * 0.045))
                            wx += size.width * 0.2
                        }
                        ctx.stroke(wave, with: .color(.white.opacity(0.85)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    }
                    // 星点/圆点
                    for _ in 0..<14 {
                        let px = rng.next() * size.width
                        let py = rng.next() * size.height * 0.5
                        let r = 1.5 + rng.next() * 2.5
                        ctx.fill(Path(ellipseIn: CGRect(x: px, y: py, width: r * 2, height: r * 2)),
                                 with: .color(Theme.ink.opacity(0.55)))
                    }
                    // 飞鸟
                    for _ in 0..<3 {
                        let bx = size.width * (0.15 + 0.7 * rng.next())
                        let by = size.height * (0.15 + 0.3 * rng.next())
                        var bird = Path()
                        bird.move(to: CGPoint(x: bx - 9, y: by))
                        bird.addQuadCurve(to: CGPoint(x: bx, y: by + 5), control: CGPoint(x: bx - 4, y: by - 5))
                        bird.addQuadCurve(to: CGPoint(x: bx + 9, y: by), control: CGPoint(x: bx + 4, y: by - 5))
                        ctx.stroke(bird, with: .color(Theme.ink.opacity(0.8)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Spacer()
                    Text(title)
                        .font(.system(size: max(15, w * 0.11), weight: .black, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(2)
                    Text("\(year)")
                        .font(.system(size: max(11, w * 0.07), weight: .bold, design: .monospaced))
                        .foregroundStyle(Theme.ink.opacity(0.65))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(w * 0.07)
            }
            .frame(width: w, height: h)
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.ink.opacity(0.25), lineWidth: 1.5))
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
