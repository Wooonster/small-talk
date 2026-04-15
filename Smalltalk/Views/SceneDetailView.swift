import SwiftUI

struct SceneDetailView: View {
    @ObservedObject var store: AppStore
    let scene: SceneType

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                TicketSectionTitle(
                    eyebrow: scene.routeCode,
                    title: scene.title,
                    bodyText: scene.subtitle
                )

                ForEach(store.cards(for: scene)) { card in
                    Button {
                        store.focus(on: card, tab: .today)
                    } label: {
                        TicketSnippetCard(card: card, isSaved: store.isSaved(card))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 110)
        }
        .background { TicketBackdrop().ignoresSafeArea() }
        .navigationTitle(scene.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
