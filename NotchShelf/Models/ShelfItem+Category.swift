import Foundation
import UniformTypeIdentifiers

/// Logical file-type group for organizing shelf items.
enum ShelfFileCategory: String, CaseIterable, Identifiable {
    case folders = "Folders"
    case images = "Images"
    case documents = "Documents"
    case media = "Media"
    case archives = "Archives"
    case other = "Other"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .folders: return "folder.fill"
        case .images: return "photo.fill.on.rectangle.fill"
        case .documents: return "doc.text.fill"
        case .media: return "play.rectangle.fill"
        case .archives: return "archivebox.fill"
        case .other: return "doc.fill"
        }
    }
}

extension ShelfItem {
    var category: ShelfFileCategory {
        var isDirectory: ObjCBool = false
        if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue {
            return .folders
        }
        if url.hasDirectoryPath {
            return .folders
        }

        let ext = url.pathExtension
        guard !ext.isEmpty, let utType = UTType(filenameExtension: ext) else {
            return .other
        }

        if utType.conforms(to: .image) {
            return .images
        }
        if utType.conforms(to: .audiovisualContent) || utType.conforms(to: .audio) || utType.conforms(to: .movie) {
            return .media
        }
        if utType.conforms(to: .archive) || ["zip", "tar", "gz", "7z", "rar", "dmg"].contains(ext.lowercased()) {
            return .archives
        }
        if utType.conforms(to: .text) || utType.conforms(to: .pdf) || utType.conforms(to: .spreadsheet)
            || utType.conforms(to: .presentation) || utType.conforms(to: .sourceCode) {
            return .documents
        }
        return .other
    }
}
