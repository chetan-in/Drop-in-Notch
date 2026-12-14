import AppKit
import os
import QuickLookThumbnailing

/// Generates and caches QuickLook thumbnails for files and folders on `@MainActor`.
@MainActor
final class ThumbnailService {
    private var cache: [URL: NSImage] = [:]
    private let logger = Logger(subsystem: "com.chetan.NotchShelf", category: "ThumbnailService")

    /// Returns a cached thumbnail if available, otherwise an immediate system file icon.
    func cachedOrPlaceholderIcon(for url: URL) -> NSImage {
        let normalized = url.standardizedFileURL
        if let cached = cache[normalized] {
            return cached
        }
        return NSWorkspace.shared.icon(forFile: normalized.path)
    }

    /// Asynchronously generates a crisp Retina-scaled thumbnail via `QLThumbnailGenerator`.
    func generateThumbnail(
        for url: URL,
        size: CGSize = CGSize(width: 64, height: 64),
        scale: CGFloat = NSScreen.main?.backingScaleFactor ?? 2.0,
        completion: @escaping @MainActor (NSImage) -> Void
    ) {
        let normalized = url.standardizedFileURL
        if let cached = cache[normalized] {
            completion(cached)
            return
        }

        let request = QLThumbnailGenerator.Request(
            fileAt: normalized,
            size: size,
            scale: scale,
            representationTypes: .all
        )

        QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { [weak self] representation, error in
            Task { @MainActor [weak self] in
                guard let self else { return }

                if let image = representation?.nsImage {
                    self.cache[normalized] = image
                    completion(image)
                    return
                }

                if let error {
                    self.logger.debug("QuickLook thumbnail fallback for \(normalized.lastPathComponent, privacy: .public): \(error.localizedDescription, privacy: .public)")
                }

                let fallback = NSWorkspace.shared.icon(forFile: normalized.path)
                self.cache[normalized] = fallback
                completion(fallback)
            }
        }
    }

    func removeCache(for url: URL) {
        cache.removeValue(forKey: url.standardizedFileURL)
    }

    func clearCache() {
        cache.removeAll()
    }
}
