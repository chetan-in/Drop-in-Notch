import AppKit
import SwiftUI

/// Animated SwiftUI container transitioning smoothly between the collapsed notch pill and expanded shelf.
struct NotchContainerView: View {
    @ObservedObject var store: ShelfStore

    var body: some View {
        let screen = store.activeScreen ?? ScreenGeometry.targetScreen()
        let collapsed = screen.map {
            ScreenGeometry.collapsedRect(
                on: $0,
                in: NSRect(origin: .zero, size: ScreenGeometry.expandedSize)
            )
        } ?? NSRect(origin: .zero, size: ScreenGeometry.fallbackPillSize)
        let notchHeight = screen.map { ScreenGeometry.notchSize(on: $0).height }
            ?? ScreenGeometry.fallbackPillSize.height

        ZStack(alignment: .top) {
            Color.clear

            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: store.isExpanded ? 20 : 12, style: .continuous)
                    .fill(Color.black.opacity(0.92))
                    .overlay(
                        RoundedRectangle(cornerRadius: store.isExpanded ? 20 : 12, style: .continuous)
                            .fill(store.isDropTargeted ? Color.accentColor.opacity(0.14) : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: store.isExpanded ? 20 : 12, style: .continuous)
                            .strokeBorder(
                                store.isDropTargeted
                                    ? Color.accentColor
                                    : Color.white.opacity(store.isExpanded ? 0.14 : 0),
                                lineWidth: store.isDropTargeted ? 2 : 1
                            )
                    )

                if store.isExpanded {
                    expandedContent(topInset: notchHeight)
                        .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
                } else if !store.items.isEmpty {
                    collapsedBadge
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                        .padding(.trailing, 8)
                }
            }
            .frame(
                width: store.isExpanded ? ScreenGeometry.expandedSize.width : collapsed.width,
                height: store.isExpanded ? ScreenGeometry.expandedSize.height : collapsed.height
            )
            .clipShape(RoundedRectangle(cornerRadius: store.isExpanded ? 20 : 12, style: .continuous))
            .animation(.spring(response: 0.32, dampingFraction: 0.8), value: store.isExpanded)
            .animation(.easeInOut(duration: 0.15), value: store.isDropTargeted)
        }
        .frame(
            width: ScreenGeometry.expandedSize.width,
            height: ScreenGeometry.expandedSize.height,
            alignment: .top
        )
    }

    private var collapsedBadge: some View {
        Text("\(store.items.count)")
            .font(.system(size: 10, weight: .semibold, design: .rounded))
            .foregroundStyle(.white.opacity(0.9))
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .background(Color.accentColor.opacity(0.85), in: Capsule())
    }

    @ViewBuilder
    private func expandedContent(topInset: CGFloat) -> some View {
        VStack(spacing: 6) {
            Spacer()
                .frame(height: max(12, topInset))

            if store.items.isEmpty {
                emptyStateView
            } else {
                shelfItemsView
            }
        }
        .padding(.bottom, 12)
    }

    private var emptyStateView: some View {
        VStack(spacing: 6) {
            Image(systemName: store.isDropTargeted ? "arrow.down.circle.fill" : "tray.and.arrow.down")
                .font(.system(size: 24))
                .foregroundStyle(store.isDropTargeted ? Color.accentColor : Color.white.opacity(0.68))

            Text(store.isDropTargeted ? "Release to drop onto shelf" : "Drop files or folders here")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(store.isDropTargeted ? Color.white : Color.white.opacity(0.8))

            if !store.isDropTargeted {
                Text("Drag items out anytime to Finder, Slack, or Mail")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.48))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 16)
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(
                    style: StrokeStyle(lineWidth: 1, dash: [5, 4])
                )
                .foregroundStyle(
                    store.isDropTargeted ? Color.accentColor.opacity(0.8) : Color.white.opacity(0.16)
                )
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
        }
    }

    private var shelfItemsView: some View {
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
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .opacity(store.isDropTargeted ? 0.35 : 1.0)

            if store.isDropTargeted {
                Label("Drop to add to shelf", systemImage: "plus.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.accentColor.opacity(0.9), in: Capsule())
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
            }
        }
    }
}
