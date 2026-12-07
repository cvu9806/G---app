import SwiftUI

/// The player's own little room: spend coins on walls, rugs and decor; see keepsakes.
struct ClosetView: View {
    @EnvironmentObject private var store: GameStore
    @State private var tab = 0
    @State private var shortOfCoins = false

    private let tabs: [(String, DecorItem.Slot)] = [("Walls", .wall), ("Rugs", .rug), ("Decor", .decor)]

    private var wall: Color { DecorItem.item(store.data.wall)?.color ?? Color(hex: 0xEDE3D6) }
    private var rug: Color { DecorItem.item(store.data.rug)?.color ?? Color(hex: 0xE8DCC8) }
    private func placed(_ id: String) -> Bool { store.data.placedDecor.contains(id) }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("My Closet").font(.display(32))
                    Spacer()
                    CoinPill(coins: store.coins)
                }
                room
                tabsBar
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                    ForEach(DecorItem.catalog.filter { $0.slot == tabs[tab].1 }) { item in
                        decorButton(item)
                    }
                }
                if shortOfCoins {
                    Text("Not enough coins yet. Help a client to earn more.")
                        .font(.ui(13, .bold)).foregroundStyle(Theme.warning)
                }
                keepsakeShelf
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
    }

    private var room: some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 26).fill(wall)
            Rectangle().fill(Color(hex: 0xD9C4A8)).frame(height: 70)
                .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 26, bottomTrailingRadius: 26))
            Ellipse().fill(rug).frame(width: 200, height: 46).padding(.bottom, 14)
            // wardrobe
            VStack(spacing: 4) {
                ForEach([ItemColor.blush, .sage, .denim], id: \.self) { c in
                    FoldedItemView(item: Item(color: c, kind: .top), height: 16).frame(width: 60)
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.paper))
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.wood))
            .padding(.bottom, 52)
            HStack(alignment: .bottom) {
                if placed("d0") { hamper }
                Spacer()
                if placed("d1") { plant }
                if placed("d2") { lamp }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 34)
        }
        .frame(height: 240)
        .animation(.easeInOut, value: store.data.wall)
        .animation(.easeInOut, value: store.data.rug)
        .animation(.spring(), value: store.data.placedDecor)
        .accessibilityElement()
        .accessibilityLabel("Your closet room")
    }

    private var hamper: some View {
        RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0xC9A57E))
            .overlay(VStack(spacing: 8) { ForEach(0..<3, id: \.self) { _ in Rectangle().fill(Color(hex: 0xA9845D)).frame(height: 2) } })
            .frame(width: 46, height: 52)
    }

    private var plant: some View {
        VStack(spacing: -6) {
            ZStack {
                Circle().fill(Color(hex: 0x9DBF9E)).frame(width: 34).offset(x: -10)
                Circle().fill(Color(hex: 0x7FA882)).frame(width: 34).offset(x: 10)
                Circle().fill(Color(hex: 0x8DB48F)).frame(width: 30).offset(y: -14)
            }
            .frame(height: 44)
            RoundedRectangle(cornerRadius: 6).fill(Color(hex: 0xD98C6A)).frame(width: 34, height: 30)
        }
    }

    private var lamp: some View {
        VStack(spacing: 0) {
            Trapezoid().fill(Color(hex: 0xF0D27A)).frame(width: 46, height: 30)
            Rectangle().fill(Theme.ink.opacity(0.6)).frame(width: 4, height: 52)
            Capsule().fill(Theme.ink.opacity(0.6)).frame(width: 30, height: 6)
        }
    }

    private var tabsBar: some View {
        HStack(spacing: 0) {
            ForEach(Array(tabs.enumerated()), id: \.offset) { i, t in
                Button { tab = i; shortOfCoins = false } label: {
                    Text(t.0)
                        .font(.ui(14, .heavy))
                        .foregroundStyle(tab == i ? Theme.teal : Theme.muted)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(RoundedRectangle(cornerRadius: 12).fill(tab == i ? Theme.card : .clear))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == i ? .isSelected : [])
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.chip))
    }

    private func decorButton(_ item: DecorItem) -> some View {
        let own = store.owns(item)
        let inUse = store.isInUse(item)
        let tag = inUse ? "IN USE" : own ? "OWNED" : "\(item.price) coins"
        return Button {
            if store.tapDecor(item) { Haptics.tap(); shortOfCoins = false } else { Haptics.error(); shortOfCoins = true }
        } label: {
            VStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 12).fill(item.color).frame(height: 54)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.ink.opacity(0.1)))
                Text(item.name).font(.ui(13, .heavy))
                Text(tag).font(.ui(11, .heavy))
                    .foregroundStyle(inUse ? Theme.teal : own ? Theme.muted : Theme.gold)
            }
            .foregroundStyle(Theme.ink)
            .padding(8)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(inUse ? Theme.teal : .clear, lineWidth: 3))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(item.name), \(tag)")
    }

    private var keepsakeShelf: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Keepsake shelf").font(.ui(16, .heavy))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(GameContent.shared.allKeepsakes) { k in
                    let have = store.data.keepsakes.contains(k.id)
                    VStack(spacing: 4) {
                        Image(systemName: have ? k.symbol : "questionmark")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(have ? Theme.terracotta : Theme.muted)
                            .frame(width: 52, height: 52)
                            .background(Circle().fill(have ? Color(hex: 0xF5D9D5) : Theme.chip))
                        Text(have ? k.name : "Hidden")
                            .font(.ui(10, .bold))
                            .foregroundStyle(Theme.muted)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .padding(16)
        .card()
    }
}

private struct Trapezoid: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + rect.width * 0.2, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.2, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
