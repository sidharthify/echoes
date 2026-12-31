// SPDX-License-Identifier: GPL-3.0-or-later

import PDFKit
import UIKit
import UniformTypeIdentifiers
import Vision

enum AttachmentError: LocalizedError {
    case unreadable(name: String)
    case scanned(name: String)

    var errorDescription: String? {
        switch self {
        case .unreadable(let name):
            "Echoes can't read \(name). Text, code, PDFs and pictures work."
        case .scanned(let name):
            "There's no text in \(name). If it's a scan, attach it as a picture."
        }
    }
}

extension Attachment {
    @concurrent
    static func load(_ file: URL) async throws -> Attachment {
        let isScoped = file.startAccessingSecurityScopedResource()
        defer {
            if isScoped {
                file.stopAccessingSecurityScopedResource()
            }
        }
        let name = file.lastPathComponent
        let data = try Data(contentsOf: file)
        let type = UTType(filenameExtension: file.pathExtension) ?? .data

        if type.conforms(to: .image) {
            return try await picture(data, name: name)
        }
        if type.conforms(to: .pdf) {
            guard let text = PDFDocument(data: data)?.string, !text.isEmpty else {
                throw AttachmentError.scanned(name: name)
            }
            return Attachment(name: name, content: .text(text))
        }
        guard let text = String(data: data, encoding: .utf8) else {
            throw AttachmentError.unreadable(name: name)
        }
        return Attachment(name: name, content: .text(text))
    }

    // models shrink pictures anyway, so there's no point in keeping or sending all of it.
    @concurrent
    static func picture(_ data: Data, name: String) async throws -> Attachment {
        guard let image = UIImage(data: data) else {
            throw AttachmentError.unreadable(name: name)
        }
        let scale = min(1, 1536 / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        guard
            let jpeg = await image.byPreparingThumbnail(ofSize: size)?.jpegData(
                compressionQuality: 0.8)
        else {
            throw AttachmentError.unreadable(name: name)
        }
        let lines = try await RecognizeTextRequest().perform(on: jpeg)
        let text = lines.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
        return Attachment(name: name, content: .picture(jpeg: jpeg, text: text))
    }
}
