import SwiftUI

struct TrendingView: View {
    @ObservedObject var store: AppStore
    @State private var selectedTag: String? = nil

    private let relativeDateFormatter: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .full
        return f
    }()

    private var allTags: [String] {
        Array(Set(TrendingStore.shared.all.flatMap(\.tags))).sorted()
    }

    private var filteredTopics: [TrendingTopic] {
        let base = TrendingStore.shared.recent(limit: 20)
        guard let tag = selectedTag else { return base }
        return base.filter { $0.tags.contains(tag) }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                TicketSectionTitle(
                    eyebrow: "TRENDING",
                    title: "What people are talking about.",
                    bodyText: ""
                )

                tagRail

                if filteredTopics.isEmpty {
                    Text("Nothing trending here yet.")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(TicketPalette.ink.opacity(0.65))
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 40)
                } else {
                    LazyVStack(spacing: 14) {
                        ForEach(filteredTopics) { topic in
                            TrendingCard(topic: topic, relativeDateFormatter: relativeDateFormatter)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 110)
        }
        .background { TicketBackdrop().ignoresSafeArea() }
    }

    private var tagRail: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                Button {
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                        selectedTag = nil
                    }
                } label: {
                    TicketChip(text: "All", isActive: selectedTag == nil)
                }
                .buttonStyle(.plain)

                ForEach(allTags, id: \.self) { tag in
                    Button {
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                            selectedTag = selectedTag == tag ? nil : tag
                        }
                    } label: {
                        TicketChip(text: tag, isActive: selectedTag == tag)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct TrendingCard: View {
    let topic: TrendingTopic
    let relativeDateFormatter: RelativeDateTimeFormatter

    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Top row: source badge
            HStack {
                sourceBadge
                Spacer()
                Text(relativeDateFormatter.localizedString(for: topic.publishedDate, relativeTo: Date()))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(TicketPalette.ink.opacity(0.45))
            }

            // Headline
            Text(topic.headline)
                .font(.system(size: 20, weight: .bold, design: .serif))
                .foregroundStyle(TicketPalette.ink)

            // Teaser
            Text(topic.teaser)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(TicketPalette.ink.opacity(0.72))
                .lineLimit(2)

            // Tags
            HStack(spacing: 8) {
                ForEach(topic.tags, id: \.self) { tag in
                    TicketChip(text: tag, isActive: false)
                }
                Spacer()
                if topic.suggestedOpener != nil {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            isExpanded.toggle()
                        }
                    } label: {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(TicketPalette.mintDeep)
                            .rotationEffect(.degrees(isExpanded ? 180 : 0))
                            .animation(.easeInOut(duration: 0.2), value: isExpanded)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Expanded opener
            if isExpanded, let opener = topic.suggestedOpener {
                HStack(spacing: 0) {
                    Rectangle()
                        .fill(TicketPalette.coral)
                        .frame(width: 3)
                        .clipShape(RoundedRectangle(cornerRadius: 2, style: .continuous))

                    VStack(alignment: .leading, spacing: 6) {
                        Text("SUGGESTED OPENER")
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .tracking(1.3)
                            .foregroundStyle(TicketPalette.mintDeep)

                        Text(opener)
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(TicketPalette.ink.opacity(0.82))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                }
                .background(TicketPalette.mist.opacity(0.6))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(TicketPalette.paper.opacity(0.9))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(TicketPalette.mintDeep.opacity(0.13), lineWidth: 1)
                )
        )
        .contentShape(Rectangle())
        .onTapGesture {
            guard topic.suggestedOpener != nil else { return }
            withAnimation(.easeInOut(duration: 0.2)) {
                isExpanded.toggle()
            }
        }
    }

    private var sourceBadge: some View {
        Text(topic.sourceLabel)
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundStyle(TicketPalette.mintDeep)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule(style: .continuous)
                    .fill(TicketPalette.mintDeep.opacity(0.12))
            )
    }
}
