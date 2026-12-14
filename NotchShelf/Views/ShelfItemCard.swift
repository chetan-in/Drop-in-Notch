import AppKit
import SwiftUI

/// Displays a single shelf item with its QuickLook thumbnail, truncated filename,
/// hover-revealed remove button, and native `NSDraggingSession` drag-out.
struct ShelfItemCard: View {
    let item: ShelfItem
    let onRemove: () -> Void
    let onDragStarted: () -> Void
    let onDragCompleted: (NSDragOperation) -> Void

    @StateObject private var hoverModel = CardHoverModel()

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(spacing: 6) {
                thumbnailImage
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                Text(item.displayName)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.92))
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(width: 72)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(hoverModel.isHovering ? 0.14 : 0.08))
            )
            .overlay {
                DragOutSourceView(
                    url: item.url,
                    dragImage: thumbnailImageNS,
                    onDragStarted: onDragStarted,
                    onDragCompleted: onDragCompleted
                )
            }

            if hoverModel.isHovering {
                Button(action: onRemove) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(.white, Color.black.opacity(0.75))
                }
                .buttonStyle(.plain)
                .offset(x: 4, y: -4)
                .transition(.opacity.combined(with: .scale(scale: 0.85)))
            }
        }
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) {
                hoverModel.isHovering = hovering
            }
        }
        .help(item.url.path)
    }

    private var thumbnailImageNS: NSImage {
        item.thumbnail ?? NSWorkspace.shared.icon(forFile: item.url.path)
    }

    private var thumbnailImage: Image {
        Image(nsImage: thumbnailImageNS)
    }
}

@MainActor
private final class CardHoverModel: ObservableObject {
    @Published var isHovering = false
}

/// AppKit `NSDraggingSource` overlay that initiates a native macOS file drag session
/// so items can be dropped into Finder, Chrome, Slack, Mail, or other apps.
private struct DragOutSourceView: NSViewRepresentable {
    let url: URL
    let dragImage: NSImage
    let onDragStarted: () -> Void
    let onDragCompleted: (NSDragOperation) -> Void

    func makeNSView(context: Context) -> DragSourceNSView {
        let view = DragSourceNSView()
        view.url = url
        view.dragImage = dragImage
        view.onDragStarted = onDragStarted
        view.onDragCompleted = onDragCompleted
        return view
    }

    func updateNSView(_ nsView: DragSourceNSView, context: Context) {
        nsView.url = url
        nsView.dragImage = dragImage
        nsView.onDragStarted = onDragStarted
        nsView.onDragCompleted = onDragCompleted
    }
}

@MainActor
private final class DragSourceNSView: NSView, NSDraggingSource {
    var url: URL?
    var dragImage: NSImage?
    var onDragStarted: (() -> Void)?
    var onDragCompleted: ((NSDragOperation) -> Void)?

    private var mouseDownLocation: NSPoint?
    private let dragThreshold: CGFloat = 4

    override func hitTest(_ point: NSPoint) -> NSView? {
        let local = convert(point, from: superview)
        // Leave the top-right corner unobstructed so the SwiftUI remove ("X") button receives clicks.
        if local.x >= bounds.maxX - 22 && local.y >= bounds.maxY - 22 {
            return nil
        }
        return super.hitTest(point)
    }

    override func mouseDown(with event: NSEvent) {
        mouseDownLocation = convert(event.locationInWindow, from: nil)
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start = mouseDownLocation, let url else { return }
        let current = convert(event.locationInWindow, from: nil)
        let distance = hypot(current.x - start.x, current.y - start.y)
        guard distance >= dragThreshold else { return }

        mouseDownLocation = nil

        let draggingItem = NSDraggingItem(pasteboardWriter: url as NSURL)
        let image = dragImage ?? NSWorkspace.shared.icon(forFile: url.path)
        let imageSize = NSSize(width: 48, height: 48)
        let frame = NSRect(
            x: current.x - imageSize.width / 2,
            y: current.y - imageSize.height / 2,
            width: imageSize.width,
            height: imageSize.height
        )
        draggingItem.setDraggingFrame(frame, contents: image)

        onDragStarted?()
        beginDraggingSession(with: [draggingItem], event: event, source: self)
    }

    override func mouseUp(with event: NSEvent) {
        mouseDownLocation = nil
    }

    nonisolated func draggingSession(
        _ session: NSDraggingSession,
        sourceOperationMaskFor context: NSDraggingContext
    ) -> NSDragOperation {
        .copy
    }

    nonisolated func draggingSession(
        _ session: NSDraggingSession,
        endedAt screenPoint: NSPoint,
        operation: NSDragOperation
    ) {
        Task { @MainActor [weak self] in
            self?.onDragCompleted?(operation)
        }
    }
}
