import AppKit
import SwiftUI

/// Displays a saved text note with one-click copy, native text drag-out, and hover remove button.
struct TextNoteCard: View {
    let note: TextNote
    let onCopy: () -> Void
    let onRemove: () -> Void
    let onDragStarted: () -> Void
    let onDragCompleted: (NSDragOperation) -> Void

    @StateObject private var viewModel = TextNoteCardModel()

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: viewModel.justCopied ? "checkmark.circle.fill" : "doc.text.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(viewModel.justCopied ? Color.green : Color.accentColor)
                    Text(viewModel.justCopied ? "Copied" : "Note")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.75))
                }

                Text(note.text)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.92))
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                    .frame(width: 112, height: 42, alignment: .topLeading)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(viewModel.isHovering ? 0.14 : 0.08))
            )
            .overlay {
                TextDragOutSourceView(
                    text: note.text,
                    onClick: {
                        onCopy()
                        viewModel.flashCopied()
                    },
                    onDragStarted: onDragStarted,
                    onDragCompleted: onDragCompleted
                )
            }

            if viewModel.isHovering {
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
                viewModel.isHovering = hovering
            }
        }
        .help(note.text)
    }
}

@MainActor
private final class TextNoteCardModel: ObservableObject {
    @Published var isHovering = false
    @Published var justCopied = false

    func flashCopied() {
        justCopied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            self?.justCopied = false
        }
    }
}

private struct TextDragOutSourceView: NSViewRepresentable {
    let text: String
    let onClick: () -> Void
    let onDragStarted: () -> Void
    let onDragCompleted: (NSDragOperation) -> Void

    func makeNSView(context: Context) -> TextDragSourceNSView {
        let view = TextDragSourceNSView()
        view.text = text
        view.onClick = onClick
        view.onDragStarted = onDragStarted
        view.onDragCompleted = onDragCompleted
        return view
    }

    func updateNSView(_ nsView: TextDragSourceNSView, context: Context) {
        nsView.text = text
        nsView.onClick = onClick
        nsView.onDragStarted = onDragStarted
        nsView.onDragCompleted = onDragCompleted
    }
}

@MainActor
private final class TextDragSourceNSView: NSView, NSDraggingSource {
    var text: String = ""
    var onClick: (() -> Void)?
    var onDragStarted: (() -> Void)?
    var onDragCompleted: ((NSDragOperation) -> Void)?

    private var mouseDownLocation: NSPoint?
    private let dragThreshold: CGFloat = 4

    override func hitTest(_ point: NSPoint) -> NSView? {
        let local = convert(point, from: superview)
        if local.x >= bounds.maxX - 22 && local.y >= bounds.maxY - 22 {
            return nil
        }
        return super.hitTest(point)
    }

    override func mouseDown(with event: NSEvent) {
        mouseDownLocation = convert(event.locationInWindow, from: nil)
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start = mouseDownLocation, !text.isEmpty else { return }
        let current = convert(event.locationInWindow, from: nil)
        let distance = hypot(current.x - start.x, current.y - start.y)
        guard distance >= dragThreshold else { return }

        mouseDownLocation = nil

        let draggingItem = NSDraggingItem(pasteboardWriter: text as NSString)
        let image = NSImage(systemSymbolName: "doc.text.fill", accessibilityDescription: nil)
            ?? NSImage(size: NSSize(width: 32, height: 32))
        let frame = NSRect(x: current.x - 16, y: current.y - 16, width: 32, height: 32)
        draggingItem.setDraggingFrame(frame, contents: image)

        onDragStarted?()
        beginDraggingSession(with: [draggingItem], event: event, source: self)
    }

    override func mouseUp(with event: NSEvent) {
        if mouseDownLocation != nil {
            mouseDownLocation = nil
            onClick?()
        }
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
