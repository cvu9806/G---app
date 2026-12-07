import SwiftUI

/// A simple paper-doll figure that wears the picked style options.
struct OutfitFigure: View {
    let client: Client
    let top: StyleOption?
    let bottom: StyleOption?
    let extra: StyleOption?

    var body: some View {
        Canvas { ctx, size in
            let cx = size.width / 2
            let s = size.height / 300
            func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
                CGRect(x: cx + x * s, y: y * s, width: w * s, height: h * s)
            }
            let skin = Color(hexString: client.skin)
            let hair = Color(hexString: client.hair)
            let outline = Color(hex: 0x2E3440).opacity(0.25)

            // legs
            ctx.fill(Path(roundedRect: r(-26, 190, 20, 90), cornerRadius: 8 * s), with: .color(skin))
            ctx.fill(Path(roundedRect: r(6, 190, 20, 90), cornerRadius: 8 * s), with: .color(skin))
            // shoes
            ctx.fill(Path(roundedRect: r(-32, 272, 28, 14), cornerRadius: 7 * s), with: .color(Color(hex: 0x4A3530)))
            ctx.fill(Path(roundedRect: r(4, 272, 28, 14), cornerRadius: 7 * s), with: .color(Color(hex: 0x4A3530)))

            // bottom
            if let b = bottom {
                let c = b.swatch
                var p = Path()
                switch b.shape {
                case .skirt:
                    p.move(to: CGPoint(x: cx - 34 * s, y: 160 * s))
                    p.addLine(to: CGPoint(x: cx + 34 * s, y: 160 * s))
                    p.addLine(to: CGPoint(x: cx + 52 * s, y: 236 * s))
                    p.addLine(to: CGPoint(x: cx - 52 * s, y: 236 * s))
                    p.closeSubpath()
                case .shorts:
                    p.addRoundedRect(in: r(-34, 158, 68, 56), cornerSize: CGSize(width: 8 * s, height: 8 * s))
                default:
                    p.addRoundedRect(in: r(-34, 158, 32, 116), cornerSize: CGSize(width: 8 * s, height: 8 * s))
                    p.addRoundedRect(in: r(2, 158, 32, 116), cornerSize: CGSize(width: 8 * s, height: 8 * s))
                    p.addRect(r(-34, 158, 68, 30))
                }
                ctx.fill(p, with: .color(c))
                ctx.stroke(p, with: .color(outline), lineWidth: 1.5)
            }

            // arms
            ctx.fill(Path(roundedRect: r(-58, 92, 18, 92), cornerRadius: 9 * s), with: .color(skin))
            ctx.fill(Path(roundedRect: r(40, 92, 18, 92), cornerRadius: 9 * s), with: .color(skin))

            // top
            if let t = top {
                var p = Path()
                p.addRoundedRect(in: r(-40, 84, 80, 84), cornerSize: CGSize(width: 18 * s, height: 18 * s))
                let sleeve: CGFloat = t.shape == .tee ? 34 : 80
                p.addRoundedRect(in: r(-60, 88, 24, sleeve), cornerSize: CGSize(width: 10 * s, height: 10 * s))
                p.addRoundedRect(in: r(36, 88, 24, sleeve), cornerSize: CGSize(width: 10 * s, height: 10 * s))
                ctx.fill(p, with: .color(t.swatch))
                ctx.stroke(p, with: .color(outline), lineWidth: 1.5)
                if t.shape == .blouse {
                    var collar = Path()
                    collar.move(to: CGPoint(x: cx - 14 * s, y: 86 * s))
                    collar.addLine(to: CGPoint(x: cx, y: 104 * s))
                    collar.addLine(to: CGPoint(x: cx + 14 * s, y: 86 * s))
                    ctx.stroke(collar, with: .color(Color(hex: 0xB9A58E)), lineWidth: 2.5 * s)
                }
                if t.shape == .sweater {
                    var rib = Path()
                    for x in stride(from: -34, through: 34, by: 8) {
                        rib.move(to: CGPoint(x: cx + CGFloat(x) * s, y: 156 * s))
                        rib.addLine(to: CGPoint(x: cx + CGFloat(x) * s, y: 166 * s))
                    }
                    ctx.stroke(rib, with: .color(.black.opacity(0.15)), lineWidth: 1.5)
                }
            }

            // neck + head + hair
            ctx.fill(Path(r(-8, 70, 16, 18)), with: .color(skin))
            ctx.fill(Path(ellipseIn: r(-30, 22, 60, 60)), with: .color(hair))
            ctx.fill(Path(ellipseIn: r(-25, 28, 50, 52)), with: .color(skin))
            ctx.fill(Path(ellipseIn: r(-28, 18, 56, 26)), with: .color(hair))
            ctx.fill(Path(ellipseIn: r(-12, 50, 5, 6)), with: .color(Color(hex: 0x2E3440)))
            ctx.fill(Path(ellipseIn: r(7, 50, 5, 6)), with: .color(Color(hex: 0x2E3440)))
            var smile = Path()
            smile.move(to: CGPoint(x: cx - 7 * s, y: 64 * s))
            smile.addQuadCurve(to: CGPoint(x: cx + 7 * s, y: 64 * s), control: CGPoint(x: cx, y: 70 * s))
            ctx.stroke(smile, with: .color(Color(hex: 0xA85A52)), lineWidth: 2 * s)

            // extra
            if let x = extra {
                let c = x.swatch
                switch x.shape {
                case .clip:
                    ctx.fill(Path(roundedRect: r(8, 24, 22, 8), cornerRadius: 4 * s), with: .color(c))
                case .hat:
                    ctx.fill(Path(ellipseIn: r(-44, 24, 88, 16)), with: .color(c))
                    ctx.fill(Path(roundedRect: r(-26, 6, 52, 26), cornerRadius: 12 * s), with: .color(c))
                case .pearls:
                    for i in 0..<7 {
                        let a = Double(i) / 6.0 * Double.pi
                        let px = cx + CGFloat(cos(a)) * 18 * s
                        let py = 84 * s + CGFloat(sin(a)) * 12 * s
                        ctx.fill(Path(ellipseIn: CGRect(x: px - 4 * s, y: py - 4 * s, width: 8 * s, height: 8 * s)), with: .color(c))
                        ctx.stroke(Path(ellipseIn: CGRect(x: px - 4 * s, y: py - 4 * s, width: 8 * s, height: 8 * s)), with: .color(outline), lineWidth: 1)
                    }
                case .scarf:
                    ctx.fill(Path(roundedRect: r(-26, 78, 52, 14), cornerRadius: 7 * s), with: .color(c))
                    ctx.fill(Path(roundedRect: r(8, 84, 12, 46), cornerRadius: 5 * s), with: .color(c))
                case .tote:
                    var strap = Path()
                    strap.addEllipse(in: r(46, 112, 34, 40))
                    ctx.stroke(strap, with: .color(c), lineWidth: 4 * s)
                    ctx.fill(Path(roundedRect: r(44, 136, 40, 44), cornerRadius: 6 * s), with: .color(c))
                default:
                    break
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(client.firstName) wearing \([top?.name, bottom?.name, extra?.name].compactMap { $0 }.joined(separator: ", "))")
    }
}
