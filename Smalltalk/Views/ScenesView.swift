import SwiftUI

struct ScenesView: View {
    @ObservedObject var store: AppStore

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    TicketSectionTitle(
                        eyebrow: "Scenes",
                        title: "Pick the room before the line.",
                        bodyText: ""
                    )

                    LazyVGrid(
                        columns: [GridItem(.flexible()), GridItem(.flexible())],
                        spacing: 16
                    ) {
                        ForEach(SceneType.allCases) { scene in
                            NavigationLink(destination: SceneDetailView(store: store, scene: scene)) {
                                SceneTileView(scene: scene, cardCount: store.cards(for: scene).count)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 110)
            }
            .background { TicketBackdrop().ignoresSafeArea() }
            .navigationBarHidden(true)
        }
    }
}

private struct SceneTileView: View {
    let scene: SceneType
    let cardCount: Int

    private var topicLabel: String {
        cardCount == 1 ? "1 topic" : "\(cardCount) topics"
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(TicketPalette.paper)
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .strokeBorder(TicketPalette.mintDeep.opacity(0.14), lineWidth: 1)
                )
                .shadow(color: TicketPalette.mintDeep.opacity(0.10), radius: 12, x: 0, y: 6)

            VStack(spacing: 0) {
                Spacer()
                Image(systemName: scene.symbol)
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundStyle(TicketPalette.mintDeep)
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    Text(scene.title)
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(TicketPalette.ink)
                    Text(scene.subtitle)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(TicketPalette.ink.opacity(0.7))
                        .lineLimit(2)
                    Text(topicLabel)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(TicketPalette.mintDeep.opacity(0.65))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
        }
        .aspectRatio(1, contentMode: .fill)
    }
}
