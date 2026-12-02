//
//  DocumentTextExtractor.swift
//  AiWriter — Services
//
//  Extracts plain text from an imported file (PDF via PDFKit, or any UTF-8
//  text file) and reports a human-readable size.
//

import Foundation
import PDFKit

enum DocumentTextExtractor {

    struct Extracted {
        let text: String
        let sizeText: String
        let symbol: String
    }

    static func extract(from url: URL) -> Extracted {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }

        let ext = url.pathExtension.lowercased()
        let size = sizeText(for: url)

        if ext == "pdf", let doc = PDFDocument(url: url) {
            return Extracted(text: doc.string ?? "", sizeText: size, symbol: "doc.richtext")
        }

        if let data = try? Data(contentsOf: url) {
            let text = String(data: data, encoding: .utf8)
                ?? String(data: data, encoding: .isoLatin1)
                ?? ""
            return Extracted(text: text, sizeText: size, symbol: symbol(for: ext))
        }

        return Extracted(text: "", sizeText: size, symbol: symbol(for: ext))
    }

    private static func sizeText(for url: URL) -> String {
        let bytes = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(bytes))
    }

    private static func symbol(for ext: String) -> String {
        switch ext {
        case "pdf":         return "doc.richtext"
        case "txt", "md":   return "doc.text"
        case "doc", "docx": return "doc"
        default:            return "doc"
        }
    }
}
