import SwiftUI

struct TrendingView: View {
    @ObservedObject var store: AppStore

    var body: some View {
        Text("Trending")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { TicketBackdrop().ignoresSafeArea() }
    }
}
