import SwiftUI

/// The core loop: grab from the basket, fold on the board, place on a shelf.
struct GameView: View {
    @StateObject private var session: GameSession
    @EnvironmentObject private var store: GameStore
    @EnvironmentObject private var ads: AdService
    let onExit: () -> Void
    @State private var confirmExit = false

    init(level: Level, client: Client, mode: PlayMode, store: GameStore,
         onSolved: @escaping (LevelResult) -> Void, onExit: @escaping () -> Void) {
        _session = StateObject(wrappedValue: GameSession(level: level, client: client, mode: mode, store: store, onSolved: onSolved))
        self.onExit = onExit
    }

    private var engine: LevelEngine { session.engine }

    var body: some View {
        ZStack {
            Theme.linen.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    header
                    rulesCard
                    wardrobe
                    workbench
                    Text(session.tip.isEmpty ? " " : session.tip)
                        .font(.ui(13, .bold))
                        .foregroundStyle(session.tipIsWarning ? Theme.warning : Theme.muted)
                        .multilineTextAlignment(.center)
                        .frame(minHeight: 18)
                        .animation(.easeInOut(duration: 0.15), value: session.tip)
                        .accessibilityAddTraits(.updatesFrequently)
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 12)
            }
            .safeAreaInset(edge: .bottom) { tools }

            if let keepsake = session.foundKeepsake {
                KeepsakeFoundView(keepsake: keepsake, client: session.client) {
                    withAnimation { session.foundKeepsake = nil }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
            } else if session.isStuck {
                stuckBanner
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: session.foundKeepsake)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: session.isStuck)
        .confirmationDialog("Leave this closet?", isPresented: $confirmExit, titleVisibility: .visible) {
            Button("Leave level", role: .destructive, action: onExit)
            Button("Keep sorting", role: .cancel) {}
        } message: {
            Text("Your progress in this level will be lost.")
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 8) {
            Button { confirmExit = true } label: {
                Image(systemName: "pause.fill")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(SoftButtonStyle())
            .clipShape(Circle())
            .accessibilityLabel("Pause")

            VStack(spacing: 0) {
                Text("Level \(session.level.id)").font(.display(22))
                Text("\(session.client.name)'s \(session.client.room.lowercased())")
                    .font(.ui(12, .heavy))
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity)

            if session.level.keepsakeId != nil {
                let found = engine.keepsakeFound
                Image(systemName: found ? "gift.fill" : "gift")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(found ? Theme.terracotta : Theme.muted)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(found ? Theme.terracottaSoft : Theme.card).shadow(color: Theme.cardShadow, radius: 0, y: 2))
                    .accessibilityLabel(found ? "Keepsake found" : "A keepsake is hidden in this basket")
            }

            VStack(spacing: 0) {
                Text(session.isZen ? "SORTED" : "MOVES")
                    .font(.ui(10, .heavy))
                    .foregroundStyle(Theme.muted)
                Text(session.isZen ? "\(engine.sortedItemCount)/\(session.level.itemCount)" : "\(engine.moves)")
                    .font(.ui(15, .heavy))
                    .monospacedDigit()
            }
            .padding(.horizontal, 10)
            .frame(minWidth: 44, minHeight: 44)
            .background(RoundedRectangle(cornerRadius: 22).fill(Theme.card).shadow(color: Theme.cardShadow, radius: 0, y: 2))
            .accessibilityElement(children: .combine)
        }
        .foregroundStyle(Theme.ink)
    }

    // MARK: Rules

    private var rulesCard: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Avatar(client: session.client, size: 28)
                Text("\(session.client.firstName)'s rules")
                    .font(.ui(14, .heavy))
                Spacer()
                modeToggle
            }
            ruleRow("Never mix items in one stack", ok: engine.noMixing)
            ForEach(Array(session.level.rules.enumerated()), id: \.offset) { _, rule in
                ruleRow(rule.text(rowCount: session.level.rowCount), ok: engine.isSatisfied(rule))
            }
            if !session.isZen {
                Text("Par \(session.level.par) moves for 3 stars")
                    .font(.ui(12, .bold))
                    .foregroundStyle(Theme.muted)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .foregroundStyle(Theme.ink)
        .card(radius: 20)
    }

    private func ruleRow(_ text: String, ok: Bool) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark")
                .font(.system(size: 10, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(Circle().fill(ok ? Theme.teal : Color(hex: 0xCFC3B4)))
            Text(text)
                .font(.ui(13, .bold))
                .foregroundStyle(ok ? Theme.teal : Theme.inkSoft)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(ok ? "kept" : "not yet")
    }

    private var modeToggle: some View {
        HStack(spacing: 0) {
            modeButton("Story", .story)
            modeButton("Zen", .zen)
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.chip))
    }

    private func modeButton(_ title: String, _ mode: PlayMode) -> some View {
        let on = session.mode == mode
        return Button { session.setMode(mode) } label: {
            Text(title)
                .font(.ui(12, .heavy))
                .foregroundStyle(on ? Theme.teal : Theme.muted)
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(RoundedRectangle(cornerRadius: 10).fill(on ? Theme.card : .clear))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    // MARK: Wardrobe

    private var rowCount: Int { (engine.shelves.count + engine.columns - 1) / engine.columns }

    private func rowLabel(_ row: Int) -> String? {
        let kinds = session.level.rules.filter { $0.type == .kindRow && $0.row == row }.compactMap(\.kind)
        if !kinds.isEmpty { return kinds.map { $0.plural.uppercased() }.joined(separator: " · ") + " ONLY" }
        if row >= session.level.rowCount { return "EXTRA SHELF" }
        return nil
    }

    private var wardrobe: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(0..<rowCount, id: \.self) { row in
                if let label = rowLabel(row) {
                    Text(label)
                        .font(.ui(11, .heavy))
                        .tracking(0.5)
                        .foregroundStyle(Theme.woodInk)
                        .padding(.top, row == 0 ? 0 : 4)
                }
                HStack(spacing: 10) {
                    ForEach(0..<engine.columns, id: \.self) { col in
                        let index = row * engine.columns + col
                        if index < engine.shelves.count {
                            shelf(index)
                        } else {
                            Color.clear.frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Theme.wood)
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Color(hex: 0xB8997A), lineWidth: 4))
                .shadow(color: Theme.woodDark, radius: 0, y: 4)
        )
        .animation(.spring(response: 0.3, dampingFraction: 0.75), value: engine.shelves)
    }

    private func shelf(_ i: Int) -> some View {
        let stack = engine.shelves[i]
        let uniform = stack.allSatisfy { $0 == stack.first }
        let rowOK = session.level.rules.allSatisfy { rule in
            guard rule.type == .kindRow, let kind = rule.kind, let r = rule.row else { return true }
            return !stack.contains { $0.kind == kind } || engine.row(of: i) == r
        }
        let full = stack.count == engine.capacity && uniform && rowOK
        let wrong = !stack.isEmpty && (!uniform || !rowOK)
        let lifted = engine.hand?.source == .shelf(i)
        let ring: Color = lifted ? Theme.terracotta : full ? Theme.teal : wrong ? Theme.wrongRing : Theme.paper
        let itemHeight: CGFloat = engine.capacity > 3 ? 16 : 20
        let height = CGFloat(engine.capacity) * (itemHeight + 3) + 16

        return Button { session.tapShelf(i) } label: {
            VStack(spacing: 3) {
                Spacer(minLength: 0)
                ForEach(Array(stack.enumerated().reversed()), id: \.offset) { _, item in
                    FoldedItemView(item: item, height: itemHeight)
                        .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .opacity))
                }
            }
            .padding(.horizontal, 6)
            .padding(.top, 6)
            .padding(.bottom, 9)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.paper)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(Color(hex: 0xEADFD1)).frame(height: 6)
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                            .padding(.horizontal, 2)
                    }
            )
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(ring, lineWidth: 3))
            .offset(x: session.shakeShelf == i ? 6 : 0)
            .animation(session.shakeShelf == i ? .default.repeatCount(3, autoreverses: true).speed(4) : .default, value: session.shakeShelf)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(shelfLabel(i, stack: stack, wrong: wrong, lifted: lifted))
    }

    private func shelfLabel(_ i: Int, stack: [Item], wrong: Bool, lifted: Bool) -> String {
        var s = "Shelf \(i + 1), row \(engine.row(of: i) + 1), \(stack.count) of \(engine.capacity)"
        if let top = stack.last { s += ", top item \(top.displayName)" }
        if wrong { s += ", breaks a rule" }
        if lifted { s += ", item lifted" }
        return s
    }

    // MARK: Basket + folding board

    private var workbench: some View {
        HStack(spacing: 12) {
            Button { session.tapBasket() } label: {
                HStack(spacing: 10) {
                    BasketIcon(topColor: basketTopColor)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Laundry").font(.ui(15, .heavy))
                        Text(engine.basketRemaining > 0 ? "\(engine.basketRemaining) left to fold" : "All folded")
                            .font(.ui(13))
                            .foregroundStyle(Theme.muted)
                    }
                    Spacer(minLength: 0)
                }
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 12)
                .frame(height: 92)
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(SoftButtonStyle())
            .accessibilityLabel("Laundry basket, \(engine.basketRemaining) items left. Tap to grab the next one")

            Button { withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { session.tapBoard() } } label: {
                VStack(spacing: 6) {
                    Group {
                        if let h = engine.hand {
                            if h.folded {
                                FoldedItemView(item: h.item, height: 24)
                                    .frame(width: 84)
                                    .transition(.scale(scale: 0.6).combined(with: .opacity))
                            } else {
                                CrumpledItemView(item: h.item)
                                    .transition(.scale(scale: 1.2).combined(with: .opacity))
                            }
                        } else {
                            Color.clear.frame(width: 70, height: 24)
                        }
                    }
                    .frame(height: 38)
                    Text(boardText)
                        .font(.ui(11, .heavy))
                        .foregroundStyle(Theme.muted)
                }
                .frame(width: 132, height: 92)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(engine.hand?.folded == false ? Color(hex: 0xFFF4EC) : .clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(boardRing, style: StrokeStyle(lineWidth: 3, dash: [7, 5]))
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(boardAccessibility)
        }
    }

    private var basketTopColor: Color {
        switch engine.nextEntry {
        case .item(let item): return item.color.fill
        case .keepsake: return Color(hex: 0xF5D9D5)
        case nil: return Color(hex: 0xEADFD1)
        }
    }

    private var boardText: String {
        guard let h = engine.hand else { return "FOLDING BOARD" }
        if !h.folded { return "TAP TO FOLD" }
        return h.source == .basket ? "READY TO PLACE" : "MOVING"
    }

    private var boardRing: Color {
        guard let h = engine.hand else { return Color(hex: 0xCFC3B4) }
        return h.folded ? Theme.teal : Theme.terracotta
    }

    private var boardAccessibility: String {
        guard let h = engine.hand else { return "Folding board, empty" }
        return h.folded ? "Holding folded \(h.item.displayName). Tap a shelf to place it" : "Crumpled \(h.item.displayName). Tap to fold"
    }

    // MARK: Tools

    private var tools: some View {
        HStack(spacing: 12) {
            toolButton("Undo", icon: "arrow.uturn.backward") { session.undo() }
                .disabled(!engine.canUndo)
                .opacity(engine.canUndo ? 1 : 0.5)
            toolButton("Restart", icon: "arrow.clockwise") { session.restart() }
            Button(action: requestShelf) {
                VStack(spacing: 2) {
                    Image(systemName: "plus").font(.system(size: 18, weight: .bold))
                    Text(store.shelfTokens > 0 ? "+1 Shelf (\(store.shelfTokens))" : "+1 Shelf").font(.ui(12, .heavy))
                }
                .foregroundStyle(Theme.terracottaInk)
                .frame(maxWidth: .infinity)
                .frame(height: 58)
                .overlay(alignment: .topTrailing) {
                    if store.shelfTokens == 0 {
                        Text("AD")
                            .font(.ui(10, .heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Capsule().fill(Theme.terracotta))
                            .offset(x: -8, y: -8)
                    }
                }
            }
            .buttonStyle(SoftButtonStyle(background: Theme.terracottaSoft, shadow: Theme.terracottaShadow))
            .disabled(engine.extraShelves >= 2)
            .opacity(engine.extraShelves >= 2 ? 0.5 : 1)
            .accessibilityLabel(store.shelfTokens > 0 ? "Add a shelf, uses 1 of \(store.shelfTokens) tokens" : "Add a shelf, watch an ad")
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background(Theme.linen)
    }

    private func toolButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon).font(.system(size: 18, weight: .bold))
                Text(title).font(.ui(12, .heavy))
            }
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 58)
        }
        .buttonStyle(SoftButtonStyle())
    }

    private func requestShelf() {
        if store.useShelfToken() {
            session.addShelf()
        } else {
            ads.showRewarded(.extraShelf) { granted in
                if granted { session.addShelf() }
            }
        }
    }

    private var stuckBanner: some View {
        VStack {
            Spacer()
            VStack(spacing: 10) {
                Text("No room for this one").font(.display(20))
                Text("Undo a move, start over, or open an extra shelf.")
                    .font(.ui(14))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                HStack(spacing: 10) {
                    Button("Undo") { session.undo() }
                        .buttonStyle(PrimaryButtonStyle(color: Theme.ink, shadow: .black, height: 50))
                    Button(store.shelfTokens > 0 ? "Use shelf" : "Watch ad: +1 shelf", action: requestShelf)
                        .buttonStyle(PrimaryButtonStyle(color: Theme.terracotta, shadow: Theme.terracottaInk, height: 50))
                        .disabled(engine.extraShelves >= 2)
                }
            }
            .foregroundStyle(Theme.ink)
            .padding(20)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Theme.paper).shadow(color: .black.opacity(0.15), radius: 20, y: 6))
            .padding(.horizontal, 14)
            .padding(.bottom, 90)
        }
    }
}

/// Pop-up when a hidden keepsake comes out of the basket.
struct KeepsakeFoundView: View {
    let keepsake: Keepsake
    let client: Client
    let onClose: () -> Void

    var body: some View {
        ZStack {
            Theme.ink.opacity(0.5).ignoresSafeArea()
            VStack(spacing: 10) {
                Text("KEEPSAKE FOUND")
                    .font(.ui(12, .heavy))
                    .tracking(0.6)
                    .foregroundStyle(Theme.terracotta)
                Image(systemName: keepsake.symbol)
                    .font(.system(size: 48, weight: .semibold))
                    .foregroundStyle(Theme.terracotta)
                    .frame(width: 120, height: 120)
                    .background(Circle().fill(Color(hex: 0xF5D9D5)))
                Text(keepsake.name)
                    .font(.display(24))
                    .multilineTextAlignment(.center)
                Text("\u{201C}\(keepsake.quote)\u{201D}")
                    .font(.ui(15).italic())
                    .foregroundStyle(Theme.inkSoft)
                    .multilineTextAlignment(.center)
                Text("— \(client.name)")
                    .font(.ui(13))
                    .foregroundStyle(Theme.muted)
                Button("Add to keepsakes", action: onClose)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 6)
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 22)
            .padding(.top, 26)
            .padding(.bottom, 22)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Theme.paper))
            .padding(24)
        }
    }
}
