import SwiftUI

/// A folded garment as it sits on a shelf. Each kind gets its own little detail.
struct FoldedItemView: View {
    let item: Item
    var height: CGFloat = 20

    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            let rect = CGRect(x: 1, y: 1, width: w - 2, height: h - 2)
            ctx.fill(Path(roundedRect: rect, cornerRadius: h * 0.3), with: .color(item.color.fill))
            ctx.fill(Path(roundedRect: CGRect(x: 5, y: 3, width: w - 10, height: h * 0.16), cornerRadius: 2),
                     with: .color(.white.opacity(0.3)))
            var p = Path()
            switch item.kind {
            case .towel:
                for x in [0.14, 0.19, 0.81, 0.86] {
                    p.move(to: CGPoint(x: w * x, y: h * 0.2))
                    p.addLine(to: CGPoint(x: w * x, y: h * 0.85))
                }
            case .top:
                p.move(to: CGPoint(x: w * 0.4, y: 1))
                p.addQuadCurve(to: CGPoint(x: w * 0.6, y: 1), control: CGPoint(x: w * 0.5, y: h * 0.55))
                p.move(to: CGPoint(x: w * 0.2, y: h * 0.25)); p.addLine(to: CGPoint(x: w * 0.2, y: h * 0.85))
                p.move(to: CGPoint(x: w * 0.8, y: h * 0.25)); p.addLine(to: CGPoint(x: w * 0.8, y: h * 0.85))
            case .bottom:
                p.move(to: CGPoint(x: 2, y: h * 0.35)); p.addLine(to: CGPoint(x: w - 2, y: h * 0.35))
                p.move(to: CGPoint(x: w * 0.5, y: h * 0.35)); p.addLine(to: CGPoint(x: w * 0.5, y: h - 2))
            case .sweater:
                p.move(to: CGPoint(x: w * 0.38, y: 1))
                p.addQuadCurve(to: CGPoint(x: w * 0.62, y: 1), control: CGPoint(x: w * 0.5, y: h * 0.45))
                for x in stride(from: 0.12, through: 0.88, by: 0.08) {
                    p.move(to: CGPoint(x: w * x, y: h * 0.68)); p.addLine(to: CGPoint(x: w * x, y: h - 2))
                }
            case .scarf:
                for x in [0.06, 0.1, 0.9, 0.94] {
                    p.move(to: CGPoint(x: w * x, y: h * 0.15)); p.addLine(to: CGPoint(x: w * x, y: h * 0.9))
                }
                p.move(to: CGPoint(x: w * 0.2, y: h * 0.5)); p.addLine(to: CGPoint(x: w * 0.8, y: h * 0.5))
            case .kids:
                let c = CGPoint(x: w * 0.5, y: h * 0.55)
                p.addEllipse(in: CGRect(x: c.x - h * 0.2, y: c.y - h * 0.2, width: h * 0.4, height: h * 0.4))
                p.move(to: CGPoint(x: w * 0.42, y: 1))
                p.addQuadCurve(to: CGPoint(x: w * 0.58, y: 1), control: CGPoint(x: w * 0.5, y: h * 0.35))
            }
            ctx.stroke(p, with: .color(item.color.line.opacity(0.6)), lineWidth: 1.8)
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

/// A crumpled garment straight from the basket, before folding.
struct CrumpleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 70, sy = rect.height / 36
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy) }
        var p = Path()
        p.move(to: pt(6, 20))
        p.addCurve(to: pt(22, 8), control1: pt(2, 10), control2: pt(14, 4))
        p.addCurve(to: pt(46, 8), control1: pt(28, 0), control2: pt(42, 2))
        p.addCurve(to: pt(62, 20), control1: pt(56, 4), control2: pt(66, 12))
        p.addCurve(to: pt(48, 32), control1: pt(68, 28), control2: pt(58, 36))
        p.addCurve(to: pt(22, 32), control1: pt(42, 37), control2: pt(28, 37))
        p.addCurve(to: pt(6, 20), control1: pt(12, 36), control2: pt(2, 28))
        p.closeSubpath()
        return p
    }
}

struct CrumpledItemView: View {
    let item: Item

    var body: some View {
        ZStack {
            CrumpleShape().fill(item.color.fill)
            Path { p in
                p.move(to: CGPoint(x: 18, y: 14)); p.addQuadCurve(to: CGPoint(x: 34, y: 20), control: CGPoint(x: 26, y: 13))
                p.move(to: CGPoint(x: 36, y: 10)); p.addQuadCurve(to: CGPoint(x: 50, y: 18), control: CGPoint(x: 40, y: 17))
                p.move(to: CGPoint(x: 22, y: 26)); p.addQuadCurve(to: CGPoint(x: 42, y: 28), control: CGPoint(x: 32, y: 24))
            }
            .stroke(item.color.line.opacity(0.55), lineWidth: 1.8)
        }
        .frame(width: 70, height: 36)
        .accessibilityHidden(true)
    }
}

/// The wicker laundry basket, with a peek of the next item on top.
struct BasketIcon: View {
    let topColor: Color

    var body: some View {
        Canvas { ctx, size in
            let sx = size.width / 62, sy = size.height / 56
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * sx, y: y * sy) }
            var cloth = Path()
            cloth.move(to: pt(12, 18))
            cloth.addCurve(to: pt(32, 12), control1: pt(16, 8), control2: pt(26, 6))
            cloth.addCurve(to: pt(50, 18), control1: pt(38, 4), control2: pt(50, 8))
            cloth.closeSubpath()
            ctx.fill(cloth, with: .color(topColor))
            var basket = Path()
            basket.move(to: pt(4, 18)); basket.addLine(to: pt(58, 18)); basket.addLine(to: pt(52, 52))
            basket.addLine(to: pt(10, 52)); basket.closeSubpath()
            ctx.fill(basket, with: .color(Color(hex: 0xC9A57E)))
            var weave = Path()
            weave.move(to: pt(8, 28)); weave.addLine(to: pt(54, 28))
            weave.move(to: pt(10, 39)); weave.addLine(to: pt(52, 39))
            weave.move(to: pt(18, 18)); weave.addLine(to: pt(21, 52))
            weave.move(to: pt(31, 18)); weave.addLine(to: pt(31, 52))
            weave.move(to: pt(44, 18)); weave.addLine(to: pt(41, 52))
            ctx.stroke(weave, with: .color(Color(hex: 0xA9845D)), lineWidth: 2.5)
        }
        .frame(width: 60, height: 54)
        .accessibilityHidden(true)
    }
}

struct Avatar: View {
    let client: Client
    var size: CGFloat = 44

    var body: some View {
        Text(client.initial)
            .font(.display(size * 0.45))
            .foregroundStyle(Color(hexString: client.avatarInk))
            .frame(width: size, height: size)
            .background(Circle().fill(Color(hexString: client.avatarBg)))
            .accessibilityHidden(true)
    }
}

struct StarsView: View {
    let stars: Int
    var size: CGFloat = 14

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: i < stars ? "star.fill" : "star")
                    .font(.system(size: size, weight: .bold))
                    .foregroundStyle(i < stars ? Theme.gold : Theme.cardShadow)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(stars) of 3 stars")
    }
}

struct CoinPill: View {
    let coins: Int

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(Color(hex: 0xF0D27A))
                .overlay(Circle().stroke(Color(hex: 0xA8862A), lineWidth: 2))
                .frame(width: 18, height: 18)
            Text(coins.formatted())
                .font(.ui(15, .heavy))
                .foregroundStyle(Theme.ink)
                .monospacedDigit()
        }
        .padding(.horizontal, 12)
        .frame(height: 36)
        .card(radius: 18)
        .accessibilityElement()
        .accessibilityLabel("\(coins) coins")
    }
}
