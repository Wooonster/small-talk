import Photos
import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct ShareImageAsset: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { asset in
            asset.data
        }
    }
}

struct ShareDraft {
    let title: String
    let image: UIImage
    let pngData: Data

    var asset: ShareImageAsset {
        ShareImageAsset(data: pngData)
    }
}

enum ShareCardRenderer {
    @MainActor
    static func render(
        card: TopicCard,
        practiceRecap: PracticeShareRecap?,
        options: ShareOptions
    ) -> ShareDraft? {
        let size = options.aspect.pointSize
        let renderer = ImageRenderer(
            content: ShareExportView(card: card, practiceRecap: practiceRecap, options: options)
                .frame(width: size.width, height: size.height)
        )
        renderer.proposedSize = ProposedViewSize(size)
        renderer.scale = options.aspect.exportScale

        guard let image = renderer.uiImage, let data = image.pngData() else {
            return nil
        }

        return ShareDraft(
            title: ShareTextFormatter.title(card: card, options: options),
            image: image,
            pngData: data
        )
    }
}

enum ShareTextFormatter {
    static func title(card: TopicCard, options: ShareOptions) -> String {
        switch options.contentType {
        case .card:
            "Smalltalk card: \(card.title)"
        case .practiceRecap:
            "Smalltalk practice: \(card.title)"
        }
    }

    static func text(card: TopicCard, practiceRecap: PracticeShareRecap?, options: ShareOptions) -> String {
        switch options.contentType {
        case .card:
            return cardText(card: card, options: options)
        case .practiceRecap:
            guard let practiceRecap else {
                return cardText(card: card, options: options)
            }
            return recapText(recap: practiceRecap, options: options)
        }
    }

    private static func cardText(card: TopicCard, options: ShareOptions) -> String {
        let variant = card.variant(for: options.tone)
        var lines = [
            "Smalltalk: \(card.title)",
            "\(card.scene.title) · \(options.tone.label)",
            "Opener: \(variant.opener)"
        ]

        if options.showFollowUp {
            lines.append("Follow-up: \(variant.followUp)")
        }

        if options.showRescue, let rescue = card.rescuePrompts.first {
            lines.append("If stuck: \(rescue.suggestedReply)")
        }

        return lines.joined(separator: "\n")
    }

    private static func recapText(recap: PracticeShareRecap, options: ShareOptions) -> String {
        var lines = [
            "Smalltalk practice recap",
            "\(recap.card.scene.title) · \(recap.tone.label) · \(recap.turnCount) turns",
            "Session note: \(recap.sessionNote)",
            "Next line: \(recap.nextLine)"
        ]

        if options.showDialogueSummary {
            let dialogue = recap.recentDialogue.map { message in
                let label = message.role == .user ? "Me" : "Partner"
                return "\(label): \(message.text)"
            }
            lines.append(contentsOf: dialogue)
        }

        return lines.joined(separator: "\n")
    }
}

enum SharePhotoSaver {
    enum SaveError: Error {
        case denied
    }

    static func savePNG(_ data: Data) async throws {
        let current = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        let status: PHAuthorizationStatus

        if current == .notDetermined {
            status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        } else {
            status = current
        }

        guard status == .authorized || status == .limited else {
            throw SaveError.denied
        }

        try await PHPhotoLibrary.shared().performChanges {
            let request = PHAssetCreationRequest.forAsset()
            request.addResource(with: .photo, data: data, options: nil)
        }
    }
}
