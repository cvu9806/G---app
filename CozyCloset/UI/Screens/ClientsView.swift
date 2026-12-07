import SwiftUI

struct ClientsView: View {
    @EnvironmentObject private var store: GameStore
    @EnvironmentObject private var router: Router
    @State private var open: String?

    private var clients: [Client] { GameContent.shared.clients }
    private var helped: Int { clients.filter { store.isComplete(client: $0) }.count }
    private var totalStars: Int { GameContent.shared.levels.reduce(0) { $0 + store.stars(for: $1.id) } }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Clients").font(.display(32))
                    Spacer()
                    Label("\(totalStars) / \(GameContent.shared.levels.count * 3)", systemImage: "star.fill")
                        .font(.ui(14, .heavy))
                        .foregroundStyle(Theme.gold)
                        .padding(.horizontal, 12)
                        .frame(height: 36)
                        .card(radius: 18)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Chapter 1 · Maple Street").font(.ui(16, .heavy))
                    Text("\(helped) of \(clients.count) clients helped")
                        .font(.ui(13)).foregroundStyle(Theme.muted)
                }
                ForEach(clients) { client in
                    clientCard(client)
                }
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .onAppear {
            if open == nil { open = GameContent.shared.client(forLevel: store.currentLevelId)?.id }
        }
    }

    private func status(_ client: Client) -> (String, Color) {
        if !store.isUnlocked(client: client) { return ("LOCKED", Theme.muted) }
        if store.isComplete(client: client) { return ("DONE", Theme.gold) }
        return ("IN PROGRESS", Theme.teal)
    }

    private func clientCard(_ client: Client) -> some View {
        let unlocked = store.isUnlocked(client: client)
        let isOpen = open == client.id && unlocked
        let (label, color) = status(client)
        return VStack(alignment: .leading, spacing: 12) {
            Button {
                withAnimation(.spring(response: 0.3)) { open = isOpen ? nil : client.id }
            } label: {
                HStack(spacing: 12) {
                    Avatar(client: client, size: 46)
                        .saturation(unlocked ? 1 : 0)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(client.name).font(.ui(17, .heavy))
                        Text("\(client.room) · Lv \(client.firstLevelId)–\(client.lastLevelId)")
                            .font(.ui(13)).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Text(label).font(.ui(11, .heavy)).foregroundStyle(color)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isOpen {
                Text("\u{201C}\(client.intro)\u{201D}")
                    .font(.ui(14).italic()).foregroundStyle(Theme.inkSoft)
                Label("Rule: \(client.rule)", systemImage: "checklist")
                    .font(.ui(13, .bold)).foregroundStyle(Theme.teal)
                let found = client.keepsakes.filter { store.data.keepsakes.contains($0.id) }.count
                Label("Keepsakes \(found) / \(client.keepsakes.count)", systemImage: "gift")
                    .font(.ui(13, .bold)).foregroundStyle(Theme.terracotta)
                HStack(spacing: 10) {
                    ForEach(client.levelIds, id: \.self) { id in
                        levelButton(id)
                    }
                }
            } else if !unlocked {
                Text("Finish the previous client to meet \(client.firstName).")
                    .font(.ui(13)).foregroundStyle(Theme.muted)
            }
        }
        .padding(16)
        .card(fill: unlocked ? Theme.card : Theme.chip)
        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(isOpen ? Theme.teal : .clear, lineWidth: 3))
    }

    private func levelButton(_ id: Int) -> some View {
        let unlocked = store.isUnlocked(id)
        return Button { router.play(id, mode: .story) } label: {
            VStack(spacing: 4) {
                Text("Lv \(id)").font(.ui(15, .heavy))
                if unlocked { StarsView(stars: store.stars(for: id), size: 11) }
                else { Image(systemName: "lock.fill").font(.system(size: 12)) }
            }
            .foregroundStyle(unlocked ? Theme.ink : Theme.muted)
            .frame(maxWidth: .infinity, minHeight: 58)
            .background(RoundedRectangle(cornerRadius: 14).fill(unlocked ? Theme.linen : Theme.chip))
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
        .accessibilityLabel(unlocked ? "Level \(id), \(store.stars(for: id)) stars" : "Level \(id), locked")
    }
}
