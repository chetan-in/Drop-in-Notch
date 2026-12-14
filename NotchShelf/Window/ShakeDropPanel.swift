import AppKit
import SwiftUI

/// Observable state for the Shake & Drop floating popup view.
@MainActor
final class ShakeDropViewModel: ObservableObject {
    @Published var isDropTargeted: Bool = false
    @Published var isVisible: Bool = false
}

/// Non-activating floating drop window that pops up near a shaken file/folder.
@MainActor
final class ShakeDropPanel: NSPanel {
    static let panelSize = NSSize(width: 196, height: 124)

    let viewModel = ShakeDropViewModel()
    private let dropContainer = DropTargetNSView()

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    init(
        onFilesDropped: @escaping ([URL]) -> Void,
        onTextDropped: @escaping (String) -> Void,
        onCloseRequested: @escaping () -> Void
    ) {
        super.init(
            contentRect: NSRect(origin: .zero, size: Self.panelSize),
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        isFloatingPanel = true
        level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isMovableByWindowBackground = false
        hidesOnDeactivate = false

        dropContainer.onDropTargetedChanged = { [weak self] targeted in
            self?.viewModel.isDropTargeted = targeted
        }
        dropContainer.onFilesDropped = { urls in
            onFilesDropped(urls)
        }
        dropContainer.onTextDropped = { text in
            onTextDropped(text)
        }

        let rootView = ShakeDropView(viewModel: viewModel, onClose: onCloseRequested)
        let hosting = NSHostingView(rootView: rootView)
        hosting.translatesAutoresizingMaskIntoConstraints = false

        dropContainer.frame = NSRect(origin: .zero, size: Self.panelSize)
        dropContainer.autoresizingMask = [.width, .height]
        dropContainer.addSubview(hosting)

        NSLayoutConstraint.activate([
            hosting.leadingAnchor.constraint(equalTo: dropContainer.leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: dropContainer.trailingAnchor),
            hosting.topAnchor.constraint(equalTo: dropContainer.topAnchor),
            hosting.bottomAnchor.constraint(equalTo: dropContainer.bottomAnchor)
        ])

        contentView = dropContainer
    }
}

private struct ShakeDropView: View {
    @ObservedObject var viewModel: ShakeDropViewModel
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.black.opacity(0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(viewModel.isDropTargeted ? Color.accentColor.opacity(0.18) : Color.clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(
                            viewModel.isDropTargeted ? Color.accentColor : Color.white.opacity(0.22),
                            lineWidth: viewModel.isDropTargeted ? 2 : 1
                        )
                )

            VStack(spacing: 6) {
                Image(systemName: viewModel.isDropTargeted ? "arrow.down.circle.fill" : "tray.and.arrow.down.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(viewModel.isDropTargeted ? Color.accentColor : Color.white.opacity(0.9))

                Text(viewModel.isDropTargeted ? "Release to add" : "Drop to Notch")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Button(action: onClose) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(.white.opacity(0.85), Color.white.opacity(0.15))
            }
            .buttonStyle(.plain)
            .padding(10)
            .help("Close")
        }
        .frame(width: ShakeDropPanel.panelSize.width, height: ShakeDropPanel.panelSize.height)
        .scaleEffect(viewModel.isVisible ? 1.0 : 0.78)
        .opacity(viewModel.isVisible ? 1.0 : 0.0)
        .animation(.spring(response: 0.28, dampingFraction: 0.76), value: viewModel.isVisible)
        .animation(.easeInOut(duration: 0.14), value: viewModel.isDropTargeted)
    }
}
