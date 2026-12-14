import AppKit
import SwiftUI

/// Observable state for the Shake & Drop floating popup view.
@MainActor
final class ShakeDropViewModel: ObservableObject {
    @Published var isDropTargeted: Bool = false
    @Published var isVisible: Bool = false
}

/// Non-activating floating drop window that pops up near a shaken file/folder
/// and displays all items currently parked in the notch shelf.
@MainActor
final class ShakeDropPanel: NSPanel {
    static let panelSize = NSSize(width: 340, height: 150)

    let viewModel = ShakeDropViewModel()
    private let dropContainer = DropTargetNSView()

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    init(
        store: ShelfStore,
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

        let rootView = ShakeDropView(
            store: store,
            settings: store.settings,
            viewModel: viewModel,
            onClose: onCloseRequested
        )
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
    @ObservedObject var store: ShelfStore
    @ObservedObject var settings: ShelfSettings
    @ObservedObject var viewModel: ShakeDropViewModel
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(settings.theme.backgroundColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(viewModel.isDropTargeted ? settings.glowColor.opacity(0.18) : Color.clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(
                            viewModel.isDropTargeted ? settings.glowColor : Color.white.opacity(0.22),
                            lineWidth: viewModel.isDropTargeted ? 2 : 1
                        )
                )

            VStack(spacing: 6) {
                HStack(spacing: 8) {
                    Button(action: onClose) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(.white.opacity(0.85), Color.white.opacity(0.15))
                    }
                    .buttonStyle(.plain)
                    .help("Close")

                    Text("Shake & Drop")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.75))

                    Spacer()

                    if !store.items.isEmpty {
                        Text("\(store.items.count)")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(settings.glowColor.opacity(0.85), in: Capsule())
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 10)

                if store.items.isEmpty {
                    VStack(spacing: 5) {
                        Image(systemName: viewModel.isDropTargeted ? "arrow.down.circle.fill" : "tray.and.arrow.down.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(viewModel.isDropTargeted ? settings.glowColor : Color.white.opacity(0.85))

                        Text(viewModel.isDropTargeted ? "Release to add to Notch" : "Drop files or folders here")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ZStack {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(store.items) { item in
                                    ShelfItemCard(
                                        item: item,
                                        onRemove: {
                                            store.remove(id: item.id)
                                        },
                                        onDragStarted: {
                                            store.isDraggingOut = true
                                        },
                                        onDragCompleted: { operation in
                                            store.isDraggingOut = false
                                            store.handleDragOutCompleted(for: item.id, operation: operation)
                                        }
                                    )
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .opacity(viewModel.isDropTargeted ? 0.35 : 1.0)

                        if viewModel.isDropTargeted {
                            Label("Drop to add to Notch", systemImage: "plus.circle.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(settings.glowColor.opacity(0.9), in: Capsule())
                        }
                    }
                }
            }
            .padding(.bottom, 8)
        }
        .frame(width: ShakeDropPanel.panelSize.width, height: ShakeDropPanel.panelSize.height)
        .scaleEffect(viewModel.isVisible ? 1.0 : 0.78)
        .opacity(viewModel.isVisible ? 1.0 : 0.0)
        .animation(.spring(response: 0.28, dampingFraction: 0.76), value: viewModel.isVisible)
        .animation(.easeInOut(duration: 0.14), value: viewModel.isDropTargeted)
    }
}
