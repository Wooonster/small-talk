import SwiftUI

struct ScenesView: View {
    @ObservedObject var store: AppStore
    @State private var selectedScene: SceneType = .office

    var body: some View {
        ZStack {
            TicketBackdrop()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    TicketSectionTitle(
                        eyebrow: "Scenes",
                        title: "Pick the room before the line.",
                        bodyText: "Start from context, not pressure. Each scene holds a small set of openers that sound lighter than a script."
                    )

                    scenePicker

                    VStack(alignment: .leading, spacing: 14) {
                        Text(selectedScene.subtitle)
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                            .foregroundStyle(TicketPalette.ink.opacity(0.72))

                        ForEach(store.cards(for: selectedScene)) { card in
                            Button {
                                store.focus(on: card, tab: .today)
                            } label: {
                                TicketSnippetCard(card: card, isSaved: store.isSaved(card))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 110)
            }
        }
    }

    private var scenePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(SceneType.allCases) { scene in
                    Button {
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                            selectedScene = scene
                        }
                    } label: {
                        TicketChip(text: "\(scene.routeCode) \(scene.title)", isActive: selectedScene == scene)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
