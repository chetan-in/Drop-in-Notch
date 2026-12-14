import AppKit
import SwiftUI

/// Overlapped stack card representing a group of shelf items of the same file type.
struct ShelfGroupCard: View {
    let category: ShelfFileCategory
    let items: [ShelfItem]
    let onExpand: () -> Void

    @StateObject private var hoverModel = GroupHoverModel()

    var body: some View {
        Button(action: onExpand) {
            VStack(spacing: 6) {
                ZStack {
                    ForEach(Array(items.prefix(3).enumerated().reversed()), id: \.element.id) { index, item in
                        let offset = CGFloat(index) * 5
                        let image = item.thumbnail ?? NSWorkspace.shared.icon(forFile: item.url.path)

                        Image(nsImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 40, height: 40)
                            .background(Color.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.22), lineWidth: 0.75)
                            )
                            .offset(x: offset - 4, y: -offset * 0.5)
                            .rotationEffect(.degrees(Double(index - 1) * 4))
                    }
                }
                .frame(width: 54, height: 48)
                .overlay(alignment: .bottomTrailing) {
                    Text("\(items.count)")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Color.accentColor, in: Capsule())
                }

                HStack(spacing: 3) {
                    Image(systemName: category.symbolName)
                        .font(.system(size: 9))
                        .foregroundStyle(.white.opacity(0.75))
                    Text(category.rawValue)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.92))
                        .lineLimit(1)
                }
                .frame(width: 72)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(hoverModel.isHovering ? 0.16 : 0.09))
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) {
                hoverModel.isHovering = hovering
            }
        }
        .help("\(category.rawValue) (\(items.count) items) — Click to expand")
    }
}

@MainActor
private final class GroupHoverModel: ObservableObject {
    @Published var isHovering = false
}
