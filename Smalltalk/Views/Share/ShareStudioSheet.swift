import SwiftUI
import UIKit

struct ShareStudioSheet: View {
    let context: ShareStudioContext

    @Environment(\.dismiss) private var dismiss
    @Binding private var sheetDetent: PresentationDetent
    @State private var options: ShareOptions
    @State private var draft: ShareDraft?
    @State private var isRendering = false
    @State private var isSaving = false
    @State private var isPosterPreviewPresented = false
    @State private var statusMessage: String?

    init(context: ShareStudioContext, sheetDetent: Binding<PresentationDetent>) {
        self.context = context
        _sheetDetent = sheetDetent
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

    private var isExpanded: Bool {
        sheetDetent == .large
    }

    private var previewStageHeight: CGFloat {
        switch (options.aspect, isExpanded) {
        case (.feed, true):
            220
        case (.story, true):
            280
        case (.feed, false):
            220
        case (.story, false):
            220
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                previewArea

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 12) {
                        primaryControls
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 14)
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
            .fullScreenCover(isPresented: $isPosterPreviewPresented) {
                if let draft {
                    SharePosterPreview(draft: draft)
                }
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
        VStack(spacing: 8) {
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
                .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .onLongPressGesture(minimumDuration: 0.35) {
                    guard draft != nil else { return }
                    isPosterPreviewPresented = true
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Poster preview")
                .accessibilityHint("Long press to preview the poster full screen")
                .accessibilityAction(named: "Preview") {
                    guard draft != nil else { return }
                    isPosterPreviewPresented = true
                }
            }
            .frame(height: previewStageHeight)

            previewMetaBar
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    private var previewMetaBar: some View {
        HStack(spacing: 10) {
            Label(options.aspect.exportPixelLabel, systemImage: "photo")
            Label(options.contentType.label, systemImage: options.contentType == .card ? "ticket" : "bubble.left.and.text.bubble.right")

            Divider()
                .frame(height: 15)
                .overlay(TicketPalette.mintDeep.opacity(0.18))

            Button {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                    sheetDetent = isExpanded ? .fraction(0.78) : .large
                }
            } label: {
                Label(isExpanded ? "Compact" : "More settings", systemImage: isExpanded ? "chevron.down" : "chevron.up")
            }
            .buttonStyle(.plain)
        }
        .font(.system(size: 12, weight: .bold, design: .rounded))
        .foregroundStyle(TicketPalette.ink.opacity(0.58))
        .lineLimit(1)
        .minimumScaleFactor(0.78)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            Capsule(style: .continuous)
                .fill(TicketPalette.paper.opacity(0.7))
        )
    }

    private var primaryControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            if context.practiceRecap != nil {
                controlPicker("Type", selection: $options.contentType) {
                    Text(ShareContentType.card.label).tag(ShareContentType.card)
                    Text(ShareContentType.practiceRecap.label).tag(ShareContentType.practiceRecap)
                }
            }

            controlPicker("Format", selection: $options.aspect) {
                ForEach(SharePosterAspect.allCases) { aspect in
                    Text(aspect.label).tag(aspect)
                }
            }

            controlPicker("Template", selection: $options.template) {
                ForEach(SharePosterTemplate.allCases) { template in
                    Text(template.label).tag(template)
                }
            }

            controlPicker("Tone", selection: $options.tone) {
                ForEach(ToneStyle.allCases) { tone in
                    Text(tone.label).tag(tone)
                }
            }

            contentControls
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(TicketPalette.paper.opacity(0.9))
        )
    }

    private var contentControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            controlGroupLabel("Content")

            LazyVGrid(columns: contentGridColumns, spacing: 8) {
                toggleChip("Chinese", systemImage: "character.book.closed", isOn: $options.showTranslation)

                if options.contentType == .card {
                    toggleChip("Follow-up", systemImage: "arrow.turn.down.right", isOn: $options.showFollowUp)
                    toggleChip("Rescue", systemImage: "lifepreserver", isOn: $options.showRescue)
                }

                if context.practiceRecap != nil, options.contentType == .practiceRecap {
                    toggleChip("Summary", systemImage: "text.bubble", isOn: $options.showDialogueSummary)
                }

                toggleChip("Signature", systemImage: "signature", isOn: $options.showBrand)
            }
        }
        .font(.system(size: 15, weight: .semibold, design: .rounded))
        .tint(TicketPalette.mintDeep)
    }

    private var contentGridColumns: [GridItem] {
        [
            GridItem(.flexible(), spacing: 8),
            GridItem(.flexible(), spacing: 8)
        ]
    }

    private func controlPicker<SelectionValue: Hashable, Content: View>(
        _ title: String,
        selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            controlGroupLabel(title)

            Picker(title, selection: selection) {
                content()
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
    }

    private func toggleChip(_ title: String, systemImage: String, isOn: Binding<Bool>) -> some View {
        Button {
            isOn.wrappedValue.toggle()
        } label: {
            HStack(spacing: 7) {
                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .bold))
                    .frame(width: 15)

                Text(title)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Spacer(minLength: 0)

                Image(systemName: isOn.wrappedValue ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 13, weight: .bold))
            }
            .foregroundStyle(isOn.wrappedValue ? TicketPalette.paper : TicketPalette.ink.opacity(0.72))
            .padding(.horizontal, 10)
            .frame(height: 34)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(isOn.wrappedValue ? TicketPalette.mintDeep : TicketPalette.mist.opacity(0.72))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(TicketPalette.mintDeep.opacity(isOn.wrappedValue ? 0 : 0.12), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(isOn.wrappedValue ? "On" : "Off")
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
        .padding(.top, 8)
        .padding(.bottom, 12)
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
            .frame(height: 44)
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

private struct SharePosterPreview: View {
    let draft: ShareDraft

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.02, green: 0.04, blue: 0.07),
                    Color(red: 0.05, green: 0.12, blue: 0.16)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Image(uiImage: draft.image)
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                .shadow(color: .black.opacity(0.42), radius: 30, x: 0, y: 18)
                .padding(.horizontal, 22)
                .padding(.vertical, 86)
                .accessibilityLabel(draft.title)

            VStack {
                HStack {
                    Spacer()

                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .heavy))
                            .foregroundStyle(TicketPalette.paper)
                            .frame(width: 42, height: 42)
                            .background(Circle().fill(Color.white.opacity(0.14)))
                            .overlay(
                                Circle()
                                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close preview")
                }
                .padding(.horizontal, 20)
                .padding(.top, 22)

                Spacer()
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
                        compactBlock(label: "ZH", text: translation, tint: palette.cardSecondary)
                    }

                    if options.showFollowUp {
                        compactBlock(label: "Follow-up", text: variant.followUp, tint: palette.cardSecondary)
                    }

                    if options.showRescue, let rescue = card.rescuePrompts.first {
                        compactBlock(label: "If stuck", text: rescue.suggestedReply, tint: palette.cardAccent)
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
                .foregroundStyle(palette.cardSecondary)

            Text(variant.opener)
                .font(.system(size: storyMode ? 25 : 21, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.cardInk)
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
                .foregroundStyle(palette.cardInk.opacity(0.78))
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
                .foregroundStyle(palette.cardSecondary)

            Text(text)
                .font(.system(size: storyMode ? 22 : 18, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.cardInk)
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
                .foregroundStyle(palette.cardAccent)
            Text(text)
                .font(.system(size: storyMode ? 14 : 12, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.cardInk.opacity(0.72))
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
                .foregroundStyle(palette.cardSecondary)

            ForEach(recap.recentDialogue) { message in
                HStack(alignment: .top, spacing: 8) {
                    Text(message.role == .user ? "Me" : "Partner")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundStyle(message.role == .user ? palette.cardAccent : palette.cardSecondary)
                        .frame(width: 44, alignment: .leading)

                    Text(message.text)
                        .font(.system(size: storyMode ? 13 : 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(palette.cardInk.opacity(0.72))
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
    let cardInk: Color
    let cardSecondary: Color
    let cardAccent: Color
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
                cardInk: TicketPalette.ink,
                cardSecondary: TicketPalette.mintDeep,
                cardAccent: TicketPalette.coral,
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
                cardInk: TicketPalette.ink,
                cardSecondary: Color(red: 0.48, green: 0.35, blue: 0.28),
                cardAccent: Color(red: 0.75, green: 0.35, blue: 0.28),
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
                        Color(red: 0.03, green: 0.08, blue: 0.15),
                        Color(red: 0.04, green: 0.28, blue: 0.34),
                        Color(red: 0.31, green: 0.16, blue: 0.45),
                        Color(red: 0.91, green: 0.40, blue: 0.30)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                card: Color(red: 1.0, green: 0.96, blue: 0.86),
                cardInk: Color(red: 0.05, green: 0.10, blue: 0.13),
                cardSecondary: Color(red: 0.02, green: 0.39, blue: 0.39),
                cardAccent: Color(red: 0.73, green: 0.22, blue: 0.18),
                ink: Color(red: 1.0, green: 0.98, blue: 0.92),
                primary: Color(red: 0.96, green: 0.72, blue: 0.35),
                secondary: Color(red: 0.74, green: 1.0, blue: 0.92),
                accent: Color(red: 1.0, green: 0.70, blue: 0.54),
                badgeText: Color(red: 0.04, green: 0.08, blue: 0.11)
            )
        }
    }
}
