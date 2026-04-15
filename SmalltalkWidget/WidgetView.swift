import WidgetKit
import SwiftUI

struct SmalltalkWidgetView: View {
    let entry: SmalltalkEntry

    var body: some View {
        let variant = entry.card.variant(for: entry.tone)

        Link(destination: URL(string: "smalltalk://practice/\(entry.card.id)")!) {
            ZStack {
                LinearGradient(
                    colors: [TicketPalette.paper, TicketPalette.mist],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                VStack(alignment: .leading, spacing: 8) {
                    // Top row
                    HStack {
                        Text("TICKET TO TALK")
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .tracking(0.8)
                            .foregroundStyle(TicketPalette.paper)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(TicketPalette.mintDeep)
                            )
                        Spacer()
                        Text(entry.card.scene.routeCode)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(TicketPalette.mintDeep.opacity(0.65))
                    }

                    // Card title
                    Text(entry.card.title)
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundStyle(TicketPalette.ink)
                        .lineLimit(2)

                    // Opener
                    Text("\"\(variant.opener)\"")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(TicketPalette.ink.opacity(0.78))
                        .lineLimit(2)

                    Spacer()

                    // Bottom row
                    HStack {
                        Text(entry.card.scene.title)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(TicketPalette.paper)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(TicketPalette.mintDeep)
                            )
                        Spacer()
                        Text("Practice →")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(TicketPalette.mintDeep)
                    }
                }
                .padding(16)
            }
        }
        .widgetURL(URL(string: "smalltalk://practice/\(entry.card.id)"))
    }
}

struct SmalltalkWidget: Widget {
    let kind = "SmalltalkWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SmalltalkTimelineProvider()) { entry in
            SmalltalkWidgetView(entry: entry)
        }
        .configurationDisplayName("Ticket to Talk")
        .description("A daily small-talk opener on your home screen.")
        .supportedFamilies([.systemMedium])
    }
}
