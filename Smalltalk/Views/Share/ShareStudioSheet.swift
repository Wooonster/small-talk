import SwiftUI
import UIKit

struct ShareStudioSheet: View {
    let context: ShareStudioContext

    @Environment(\.dismiss) private var dismiss
    @State private var options: ShareOptions
    @State private var draft: ShareDraft?
    @State private var isRendering = false
    @State private var isSaving = false
    @State private var statusMessage: String?

    init(context: ShareStudioContext) {
        self.context = context
        let initialType: ShareContentType = context.practiceRecap == nil ? .card : context.initialContentType
        _options = State(initialValue: ShareOptions(contentType: initialType, tone: context.tone))
    }

    private var activeRecap: PracticeShareRecap? {
        options.contentType == .practiceRecap ? context.practiceRecap : nil
    }

    private var renderKey: String {
        [
            context.card.id,
            context.practiceRecap?.messages.count.description ?? "none",
            options.contentType.rawValue,
            options.template.rawValue,
            options.aspect.rawValue,
            options.tone.rawValue,
            options.showTranslation.description,
            options.showFollowUp.description,
            options.showRescue.description,
            options.showBrand.description,
            options.showDialogueSummary.description
        ].joined(separator: "-")
    }

    private var previewStageHeight: CGFloat {
        options.aspect == .feed ? 380 : 460
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                previewArea

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        primaryControls
                        contentControls
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 18)
                }

                actionBar
            }
            .background(TicketPalette.mist.opacity(0.55).ignoresSafeArea())
            .navigationTitle("Share Studio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(TicketPalette.mintDeep)
                }
            }
            .task(id: renderKey) {
                await renderDraft()
            }
            .overlay(alignment: .bottom) {
                if let statusMessage {
                    Text(statusMessage)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(TicketPalette.paper)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Capsule(style: .continuous).fill(TicketPalette.ink.opacity(0.92)))
                        .padding(.bottom, 86)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
    }

    private var previewArea: some View {
        VStack(spacing: 12) {
            GeometryReader { proxy in
                let posterSize = options.aspect.pointSize
                let posterAspect = posterSize.width / posterSize.height
                let availableWidth = max(proxy.size.width - 34, 1)
                let availableHeight = max(proxy.size.height - 24, 1)
                let posterWidth = min(availableWidth, availableHeight * posterAspect)
                let posterHeight = posterWidth / posterAspect

                ZStack {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(TicketPalette.paper.opacity(0.82))
                        .frame(width: posterWidth + 18, height: posterHeight + 18)
                        .shadow(color: TicketPalette.mintDeep.opacity(0.14), radius: 24, x: 0, y: 14)

                    if let draft {
                        Image(uiImage: draft.image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: posterWidth, height: posterHeight)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .shadow(color: TicketPalette.ink.opacity(0.13), radius: 14, x: 0, y: 8)
                            .accessibilityHidden(true)
                    }

                    if isRendering {
                        ProgressView()
                            .tint(TicketPalette.mintDeep)
                            .padding(14)
                            .background(Circle().fill(TicketPalette.paper.opacity(0.94)))
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .frame(height: previewStageHeight)

            HStack(spacing: 14) {
                Label(options.aspect.exportPixelLabel, systemImage: "photo")
                Label(options.contentType.label, systemImage: options.contentType == .card ? "ticket" : "bubble.left.and.text.bubble.right")
            }
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundStyle(TicketPalette.ink.opacity(0.58))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule(style: .continuous)
                    .fill(TicketPalette.paper.opacity(0.7))
            )
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 8)
    }

    private var primaryControls: some View {
        VStack(alignment: .leading, spacing: 14) {
            if context.practiceRecap != nil {
                controlGroupLabel("Type")
                Picker("Type", selection: $options.contentType) {
                    Text(ShareContentType.card.label).tag(ShareContentType.card)
                    Text(ShareContentType.practiceRecap.label).tag(ShareContentType.practiceRecap)
                }
                .pickerStyle(.segmented)
            }

            controlGroupLabel("Format")
            Picker("Format", selection: $options.aspect) {
                ForEach(SharePosterAspect.allCases) { aspect in
                    Text(aspect.label).tag(aspect)
                }
            }
            .pickerStyle(.segmented)

            controlGroupLabel("Template")
            Picker("Template", selection: $options.template) {
                ForEach(SharePosterTemplate.allCases) { template in
                    Text(template.label).tag(template)
                }
            }
            .pickerStyle(.segmented)

            controlGroupLabel("Tone")
            Picker("Tone", selection: $options.tone) {
                ForEach(ToneStyle.allCases) { tone in
                    Text(tone.label).tag(tone)
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(TicketPalette.paper.opacity(0.9))
        )
    }

    private var contentControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            controlGroupLabel("Content")

            Toggle("Chinese translation", isOn: $options.showTranslation)

            if options.contentType == .card {
                Toggle("Follow-up line", isOn: $options.showFollowUp)
                Toggle("Rescue line", isOn: $options.showRescue)
            }

            if context.practiceRecap != nil, options.contentType == .practiceRecap {
                Toggle("Dialogue summary", isOn: $options.showDialogueSummary)
            }

            Toggle("Smalltalk signature", isOn: $options.showBrand)
        }
        .font(.system(size: 15, weight: .semibold, design: .rounded))
        .tint(TicketPalette.mintDeep)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(TicketPalette.paper.opacity(0.9))
        )
    }

    private var actionBar: some View {
        HStack(spacing: 10) {
            if let draft {
                ShareLink(
                    item: draft.asset,
                    preview: SharePreview(draft.title, image: Image(uiImage: draft.image))
                ) {
                    actionLabel("Share", systemImage: "square.and.arrow.up.fill", isPrimary: true)
                }
                .buttonStyle(.plain)
            } else {
                Button {} label: {
                    actionLabel("Share", systemImage: "square.and.arrow.up.fill", isPrimary: true)
                }
                .buttonStyle(.plain)
                .disabled(true)
                .opacity(0.55)
            }

            Button {
                Task {
                    await saveDraft()
                }
            } label: {
                actionLabel(isSaving ? "Saving" : "Save", systemImage: "square.and.arrow.down.fill", isPrimary: false)
            }
            .buttonStyle(.plain)
            .disabled(draft == nil || isSaving)
            .opacity(draft == nil ? 0.55 : 1)

            Button {
                copyText()
            } label: {
                actionLabel("Copy", systemImage: "doc.on.doc.fill", isPrimary: false)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 18)
        .background(
            Rectangle()
                .fill(Color(.systemBackground).opacity(0.98))
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func controlGroupLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .heavy, design: .rounded))
            .foregroundStyle(TicketPalette.mintDeep.opacity(0.78))
    }

    private func actionLabel(_ title: String, systemImage: String, isPrimary: Bool) -> some View {
        Label(title, systemImage: systemImage)
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(isPrimary ? TicketPalette.paper : TicketPalette.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(isPrimary ? TicketPalette.mintDeep : TicketPalette.paper)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(TicketPalette.mintDeep.opacity(isPrimary ? 0 : 0.14), lineWidth: 1)
            )
    }

    @MainActor
    private func renderDraft() async {
        isRendering = true
        await Task.yield()
        draft = ShareCardRenderer.render(card: context.card, practiceRecap: activeRecap, options: options)
        isRendering = false
    }

    @MainActor
    private func saveDraft() async {
        guard let draft else { return }

        isSaving = true
        do {
            try await SharePhotoSaver.savePNG(draft.pngData)
            showStatus("Saved to Photos")
        } catch {
            showStatus("Photos access needed")
        }
        isSaving = false
    }

    @MainActor
    private func copyText() {
        UIPasteboard.general.string = ShareTextFormatter.text(
            card: context.card,
            practiceRecap: activeRecap,
            options: options
        )
        showStatus("Text copied")
    }

    @MainActor
    private func showStatus(_ text: String) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
            statusMessage = text
        }
        Task {
            try? await Task.sleep(for: .seconds(1.7))
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.18)) {
                    if statusMessage == text {
                        statusMessage = nil
                    }
                }
            }
        }
    }
}

struct ShareExportView: View {
    let card: TopicCard
    let practiceRecap: PracticeShareRecap?
    let options: ShareOptions

    var body: some View {
        if options.contentType == .practiceRecap, let practiceRecap {
            PracticeRecapPosterView(recap: practiceRecap, options: options)
        } else {
            SharePosterView(card: card, options: options)
        }
    }
}

struct SharePosterView: View {
    let card: TopicCard
    let options: ShareOptions

    private var variant: ToneVariant {
        card.variant(for: options.tone)
    }

    private var palette: SharePosterPalette {
        SharePosterPalette.palette(for: options.template)
    }

    private var storyMode: Bool {
        options.aspect == .story
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                palette.background

                VStack(alignment: .leading, spacing: storyMode ? 22 : 16) {
                    header

                    VStack(alignment: .leading, spacing: 10) {
                        Text(card.title)
                            .font(.system(size: storyMode ? 38 : 30, weight: .bold, design: .serif))
                            .foregroundStyle(palette.ink)
                            .lineLimit(3)
                            .minimumScaleFactor(0.72)

                        Text(card.hookLine)
                            .font(.system(size: storyMode ? 17 : 15, weight: .medium, design: .rounded))
                            .foregroundStyle(palette.ink.opacity(0.72))
                            .lineLimit(storyMode ? 3 : 2)
                    }

                    openerBlock

                    if options.showTranslation, let translation = card.dialogues.first(where: { $0.speaker == .you })?.translation {
                        compactBlock(label: "ZH", text: translation, tint: palette.secondary)
                    }

                    if options.showFollowUp {
                        compactBlock(label: "Follow-up", text: variant.followUp, tint: palette.secondary)
                    }

                    if options.showRescue, let rescue = card.rescuePrompts.first {
                        compactBlock(label: "If stuck", text: rescue.suggestedReply, tint: palette.accent)
                    }

                    Spacer(minLength: 0)

                    footer
                }
                .padding(storyMode ? 34 : 26)
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
            }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text("TICKET TO TALK")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundStyle(palette.badgeText)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule(style: .continuous).fill(palette.primary))

                Text("Route \(card.scene.routeCode)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.secondary.opacity(0.78))
            }

            Spacer()

            Image(systemName: card.scene.symbol)
                .font(.system(size: 21, weight: .bold))
                .foregroundStyle(palette.primary)
                .frame(width: 48, height: 48)
                .background(Circle().fill(palette.card.opacity(0.9)))
        }
    }

    private var openerBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Opener")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .foregroundStyle(palette.secondary)

            Text(variant.opener)
                .font(.system(size: storyMode ? 25 : 21, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.ink)
                .lineLimit(storyMode ? 4 : 3)
                .minimumScaleFactor(0.68)
        }
        .padding(storyMode ? 20 : 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(palette.card.opacity(0.92))
        )
    }

    private func compactBlock(label: String, text: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundStyle(tint)
            Text(text)
                .font(.system(size: storyMode ? 15 : 13, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.ink.opacity(0.78))
                .lineLimit(storyMode ? 3 : 2)
                .minimumScaleFactor(0.72)
        }
        .padding(.horizontal, storyMode ? 16 : 14)
        .padding(.vertical, storyMode ? 13 : 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(palette.card.opacity(0.68))
        )
    }

    private var footer: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                Text(card.scene.title)
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundStyle(palette.ink)
                Text(options.tone.label)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.secondary)
            }

            Spacer()

            if options.showBrand {
                Text("Smalltalk")
                    .font(.system(size: 15, weight: .heavy, design: .serif))
                    .foregroundStyle(palette.ink.opacity(0.74))
            }
        }
    }
}

struct PracticeRecapPosterView: View {
    let recap: PracticeShareRecap
    let options: ShareOptions

    private var palette: SharePosterPalette {
        SharePosterPalette.palette(for: options.template)
    }

    private var storyMode: Bool {
        options.aspect == .story
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                palette.background

                VStack(alignment: .leading, spacing: storyMode ? 22 : 16) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 7) {
                            Text("PRACTICE RECAP")
                                .font(.system(size: 13, weight: .heavy, design: .rounded))
                                .foregroundStyle(palette.badgeText)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Capsule(style: .continuous).fill(palette.primary))

                            Text("\(recap.card.scene.title) · \(recap.tone.label) · \(recap.turnCount) turns")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(palette.secondary)
                        }

                        Spacer()

                        Image(systemName: "bubble.left.and.text.bubble.right.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(palette.primary)
                            .frame(width: 48, height: 48)
                            .background(Circle().fill(palette.card.opacity(0.9)))
                    }

                    Text(recap.card.title)
                        .font(.system(size: storyMode ? 36 : 29, weight: .bold, design: .serif))
                        .foregroundStyle(palette.ink)
                        .lineLimit(3)
                        .minimumScaleFactor(0.72)

                    highlightBlock(label: "Session note", text: recap.sessionNote)
                    highlightBlock(label: "Next line", text: recap.nextLine)

                    if options.showTranslation, let translation = recap.card.dialogues.first(where: { $0.speaker == .you })?.translation {
                        compactBlock(label: "ZH anchor", text: translation)
                    }

                    if options.showDialogueSummary {
                        dialogueBlock
                    }

                    Spacer(minLength: 0)

                    HStack(alignment: .bottom) {
                        Text("Keep it short, curious, and easy to answer.")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(palette.ink.opacity(0.66))
                            .lineLimit(2)

                        Spacer()

                        if options.showBrand {
                            Text("Smalltalk")
                                .font(.system(size: 15, weight: .heavy, design: .serif))
                                .foregroundStyle(palette.ink.opacity(0.74))
                        }
                    }
                }
                .padding(storyMode ? 34 : 26)
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
            }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
    }

    private func highlightBlock(label: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(label)
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .foregroundStyle(palette.secondary)

            Text(text)
                .font(.system(size: storyMode ? 22 : 18, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.ink)
                .lineLimit(storyMode ? 4 : 3)
                .minimumScaleFactor(0.68)
        }
        .padding(storyMode ? 18 : 15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(palette.card.opacity(0.9))
        )
    }

    private func compactBlock(label: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundStyle(palette.accent)
            Text(text)
                .font(.system(size: storyMode ? 14 : 12, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.ink.opacity(0.72))
                .lineLimit(2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(palette.card.opacity(0.65))
        )
    }

    private var dialogueBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Recent dialogue")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundStyle(palette.secondary)

            ForEach(recap.recentDialogue) { message in
                HStack(alignment: .top, spacing: 8) {
                    Text(message.role == .user ? "Me" : "Partner")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundStyle(message.role == .user ? palette.accent : palette.secondary)
                        .frame(width: 44, alignment: .leading)

                    Text(message.text)
                        .font(.system(size: storyMode ? 13 : 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(palette.ink.opacity(0.72))
                        .lineLimit(2)
                        .minimumScaleFactor(0.76)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(palette.card.opacity(0.7))
        )
    }
}

struct SharePosterPalette {
    let background: LinearGradient
    let card: Color
    let ink: Color
    let primary: Color
    let secondary: Color
    let accent: Color
    let badgeText: Color

    static func palette(for template: SharePosterTemplate) -> SharePosterPalette {
        switch template {
        case .ticket:
            SharePosterPalette(
                background: LinearGradient(
                    colors: [TicketPalette.mist, TicketPalette.paper, TicketPalette.mint.opacity(0.28)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                card: TicketPalette.paper,
                ink: TicketPalette.ink,
                primary: TicketPalette.mintDeep,
                secondary: TicketPalette.mintDeep,
                accent: TicketPalette.coral,
                badgeText: TicketPalette.paper
            )
        case .quiet:
            SharePosterPalette(
                background: LinearGradient(
                    colors: [
                        Color(red: 0.96, green: 0.97, blue: 0.94),
                        Color(red: 0.86, green: 0.92, blue: 0.90),
                        Color(red: 0.99, green: 0.96, blue: 0.88)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                card: Color(red: 1.0, green: 0.99, blue: 0.95),
                ink: TicketPalette.ink,
                primary: Color(red: 0.26, green: 0.44, blue: 0.40),
                secondary: Color(red: 0.48, green: 0.35, blue: 0.28),
                accent: Color(red: 0.75, green: 0.35, blue: 0.28),
                badgeText: Color(red: 1.0, green: 0.99, blue: 0.95)
            )
        case .bold:
            SharePosterPalette(
                background: LinearGradient(
                    colors: [
                        Color(red: 0.07, green: 0.16, blue: 0.16),
                        Color(red: 0.08, green: 0.38, blue: 0.35),
                        Color(red: 0.98, green: 0.58, blue: 0.49)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                card: Color(red: 1.0, green: 0.97, blue: 0.88),
                ink: Color(red: 0.08, green: 0.14, blue: 0.14),
                primary: Color(red: 1.0, green: 0.97, blue: 0.88),
                secondary: Color(red: 0.09, green: 0.46, blue: 0.43),
                accent: Color(red: 0.88, green: 0.25, blue: 0.22),
                badgeText: TicketPalette.ink
            )
        }
    }
}
