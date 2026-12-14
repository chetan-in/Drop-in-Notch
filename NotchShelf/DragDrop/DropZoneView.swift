import AppKit
import os
import SwiftUI

/// SwiftUI wrapper around an AppKit `NSDraggingDestination` view accepting multiple files and folders.
struct DropZoneView: NSViewRepresentable {
    @ObservedObject var store: ShelfStore

    func makeNSView(context: Context) -> DropTargetNSView {
        let view = DropTargetNSView()
        view.onDropTargetedChanged = { [weak store] targeted in
            Task { @MainActor in
                store?.isDropTargeted = targeted
            }
        }
        view.onFilesDropped = { [weak store] urls in
            Task { @MainActor in
                store?.add(urls: urls)
                store?.isDropTargeted = false
            }
        }
        return view
    }

    func updateNSView(_ nsView: DropTargetNSView, context: Context) {}
}

/// AppKit `NSView` implementing `NSDraggingDestination` for `NSPasteboard.PasteboardType.fileURL`.
@MainActor
class DropTargetNSView: NSView {
    var onDropTargetedChanged: ((Bool) -> Void)?
    var onFilesDropped: (([URL]) -> Void)?
    private let logger = Logger(subsystem: "com.chetan.NotchShelf", category: "DropTargetNSView")

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        registerForDraggedTypes([.fileURL])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard canReadFileURLs(from: sender.draggingPasteboard) else {
            return []
        }
        logger.debug("draggingEntered with file URL(s)")
        onDropTargetedChanged?(true)
        return .copy
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard canReadFileURLs(from: sender.draggingPasteboard) else {
            return []
        }
        return .copy
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        onDropTargetedChanged?(false)
    }

    override func draggingEnded(_ sender: NSDraggingInfo) {
        onDropTargetedChanged?(false)
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let urls = extractFileURLs(from: sender.draggingPasteboard)
        onDropTargetedChanged?(false)
        logger.info("performDragOperation received \(urls.count) file URL(s)")
        guard !urls.isEmpty else { return false }
        onFilesDropped?(urls)
        return true
    }

    private func canReadFileURLs(from pasteboard: NSPasteboard) -> Bool {
        pasteboard.canReadObject(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true])
    }

    private func extractFileURLs(from pasteboard: NSPasteboard) -> [URL] {
        guard let objects = pasteboard.readObjects(
            forClasses: [NSURL.self],
            options: [.urlReadingFileURLsOnly: true]
        ) as? [URL] else {
            return []
        }
        return objects
    }
}
