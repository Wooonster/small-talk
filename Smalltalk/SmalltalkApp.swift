import SwiftUI

@main
struct SmalltalkApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            ContentView(store: store)
                .onOpenURL { url in
                    guard
                        let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
                        components.scheme == "smalltalk",
                        components.host == "practice"
                    else { return }
                    let cardID = components.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
                    guard !cardID.isEmpty,
                          let card = store.cards.first(where: { $0.id == cardID })
                    else { return }
                    store.focus(on: card, tab: .practice)
                }
        }
    }
}
