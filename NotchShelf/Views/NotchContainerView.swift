import AppKit
import SwiftUI

/// Animated SwiftUI container transitioning smoothly between the collapsed notch pill and expanded shelf.
struct NotchContainerView: View {
    @ObservedObject var store: ShelfStore
    let screen: NSScreen

    var body: some View {
        let collapsed = ScreenGeometry.collapsedRect(
            on: screen,
            in: NSRect(origin: .zero, size: ScreenGeometry.expandedSize)
        )
        let notchHeight = ScreenGeometry.notchSize(on: screen).height

        ZStack(alignment: .top) {
            Color.clear

            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: store.isExpanded ? 20 : 12, style: .continuous)
                    .fill(Color.black.opacity(0.92))
                    .overlay(
                        RoundedRectangle(cornerRadius: store.isExpanded ? 20 : 12, style: .continuous)
                            .strokeBorder(
                                store.isDropTargeted ? Color.accentColor.opacity(0.9) : Color.white.opacity(0.14),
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
            .background {
                DropZoneView(store: store)
            }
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
        VStack(spacing: 8) {
            Spacer()
                .frame(height: max(12, topInset))

            if store.items.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: store.isDropTargeted ? "arrow.down.circle.fill" : "tray.and.arrow.down")
                        .font(.system(size: 24))
                        .foregroundStyle(store.isDropTargeted ? Color.accentColor : Color.white.opacity(0.65))
                    Text(store.isDropTargeted ? "Release to add to shelf" : "Drop files or folders here")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.75))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(store.items) { item in
                            HStack(spacing: 6) {
                                Image(systemName: item.url.hasDirectoryPath ? "folder.fill" : "doc.fill")
                                    .foregroundStyle(.white.opacity(0.85))
                                Text(item.displayName)
                                    .font(.caption)
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                    .frame(maxWidth: 110, alignment: .leading)
                                Button {
                                    store.remove(id: item.id)
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.caption)
                                        .foregroundStyle(.white.opacity(0.6))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(.bottom, 12)
    }
}
