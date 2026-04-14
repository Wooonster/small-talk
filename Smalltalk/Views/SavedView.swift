import SwiftUI

struct SavedView: View {
    @ObservedObject var store: AppStore

    var body: some View {
        ZStack {
            TicketBackdrop()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    TicketSectionTitle(
                        eyebrow: "Saved",
                        title: "Keep the lines you want nearby.",
                        bodyText: "Your bookmarks, recent cards, and practice history stay local on the device for quick return visits."
                    )

                    savedSection
                    recentCardsSection
                    recentPracticeSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 110)
            }
        }
    }

    private var savedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Bookmarks")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(TicketPalette.ink)

            if store.savedCards.isEmpty {
                emptyState("Save the cards that feel like your voice.")
            } else {
                ForEach(store.savedCards) { card in
                    Button {
                        store.focus(on: card, tab: .today)
                    } label: {
                        TicketSnippetCard(card: card, isSaved: true)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var recentCardsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recently viewed")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(TicketPalette.ink)

            ForEach(store.recentCards.prefix(4)) { card in
                Button {
                    store.focus(on: card, tab: .today)
                } label: {
                    TicketSnippetCard(card: card, isSaved: store.isSaved(card))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var recentPracticeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent practice")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(TicketPalette.ink)

            if store.recentPracticeSessions.isEmpty {
                emptyState("A few practice rounds will show up here.")
            } else {
                ForEach(store.recentPracticeSessions.prefix(3)) { session in
                    if let card = store.sessionCard(for: session) {
                        Button {
                            store.focus(on: card, tab: .practice)
                            store.selectTone(session.tone)
                        } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(card.title)
                                        .font(.system(size: 20, weight: .bold, design: .serif))
                                        .foregroundStyle(TicketPalette.ink)
                                    Spacer()
                                    TicketChip(text: session.tone.label, isActive: true)
                                }

                                Text(session.feedbackSummary ?? "A steady, low-pressure run.")
                                    .font(.system(size: 14, weight: .medium, design: .rounded))
                                    .foregroundStyle(TicketPalette.ink.opacity(0.68))

                                Text("\(session.history.count) turns • \(card.scene.title)")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(TicketPalette.mintDeep.opacity(0.68))
                            }
                            .padding(20)
                            .background(
                                RoundedRectangle(cornerRadius: 28, style: .continuous)
                                    .fill(TicketPalette.paper.opacity(0.9))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func emptyState(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 15, weight: .medium, design: .rounded))
            .foregroundStyle(TicketPalette.ink.opacity(0.65))
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(TicketPalette.paper.opacity(0.82))
            )
    }
}
