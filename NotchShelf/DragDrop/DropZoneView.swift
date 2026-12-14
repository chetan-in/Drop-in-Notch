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
        view.onTextDropped = { [weak store] text in
            Task { @MainActor in
                store?.addNote(text)
                store?.isDropTargeted = false
            }
        }
        return view
    }

    func updateNSView(_ nsView: DropTargetNSView, context: Context) {}
}

/// AppKit `NSView` implementing `NSDraggingDestination` for file URLs and dragged text.
@MainActor
class DropTargetNSView: NSView {
    var onDropTargetedChanged: ((Bool) -> Void)?
    var onFilesDropped: (([URL]) -> Void)?
    var onTextDropped: ((String) -> Void)?
    private let logger = Logger(subsystem: "com.chetan.NotchShelf", category: "DropTargetNSView")

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        registerForDraggedTypes([.fileURL, .string])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard canAcceptDrag(from: sender.draggingPasteboard) else {
            return []
        }
        logger.debug("draggingEntered with supported pasteboard payload")
        onDropTargetedChanged?(true)
        return .copy
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard canAcceptDrag(from: sender.draggingPasteboard) else {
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
        let pasteboard = sender.draggingPasteboard
        onDropTargetedChanged?(false)

        let urls = extractFileURLs(from: pasteboard)
        if !urls.isEmpty {
            logger.info("performDragOperation received \(urls.count) file URL(s)")
            onFilesDropped?(urls)
            return true
        }

        if let text = pasteboard.string(forType: .string),
           !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            logger.info("performDragOperation received dragged text note")
            onTextDropped?(text)
            return true
        }

        return false
    }

    private func canAcceptDrag(from pasteboard: NSPasteboard) -> Bool {
        if canReadFileURLs(from: pasteboard) {
            return true
        }
        if let text = pasteboard.string(forType: .string),
           !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return true
        }
        return false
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
