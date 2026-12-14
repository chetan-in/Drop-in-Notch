import AppKit
import SwiftUI

/// Animated SwiftUI container transitioning smoothly between the collapsed notch pill and expanded shelf,
/// with Files/Notes tabs and continuous edge glow when items are parked in the notch.
struct NotchContainerView: View {
    @ObservedObject var store: ShelfStore
    @ObservedObject var settings: ShelfSettings
    let onOpenSettings: () -> Void
    @StateObject private var noteDraft = NoteDraftModel()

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

        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !store.hasAnyContent)) { context in
            let glowStrength = glowLevel(at: context.date)
            let offsetPadding = store.hasAnyContent ? CGFloat(settings.glowOffset) : 0
            let collapsedGlowWidthPadding: CGFloat = (!store.isExpanded && store.hasAnyContent) ? (2 + offsetPadding * 2) : 0
            let collapsedGlowHeightPadding: CGFloat = (!store.isExpanded && store.hasAnyContent) ? (1 + offsetPadding) : 0
            let targetWidth = store.isExpanded
                ? ScreenGeometry.expandedSize.width
                : (collapsed.width + collapsedGlowWidthPadding)
            let targetHeight = store.isExpanded
                ? ScreenGeometry.expandedSize.height
                : (collapsed.height + collapsedGlowHeightPadding)

            ZStack(alignment: .top) {
                Color.clear

                ZStack(alignment: .top) {
                    RoundedRectangle(cornerRadius: store.isExpanded ? 20 : 12, style: .continuous)
                        .fill(settings.theme.backgroundColor)
                        .overlay(
                            RoundedRectangle(cornerRadius: store.isExpanded ? 20 : 12, style: .continuous)
                                .fill(store.isDropTargeted ? settings.glowColor.opacity(0.14) : Color.clear)
                        )

                    if store.isExpanded {
                        expandedContent(topInset: notchHeight)
                            .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
                    }
                }
                .frame(width: targetWidth, height: targetHeight)
                .clipShape(RoundedRectangle(cornerRadius: store.isExpanded ? 20 : 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: store.isExpanded ? 20 : 12, style: .continuous)
                        .strokeBorder(
                            edgeBorderColor(glowStrength: glowStrength),
                            lineWidth: edgeBorderWidth(glowStrength: glowStrength)
                        )
                        .padding(store.hasAnyContent ? -CGFloat(settings.glowOffset) * 0.25 : 0)
                )
                .shadow(
                    color: store.hasAnyContent
                        ? settings.glowColor.opacity(settings.glowOpacity * (0.25 + 0.75 * glowStrength))
                        : .clear,
                    radius: store.hasAnyContent ? CGFloat(settings.glowSize) * (0.4 + 0.6 * glowStrength) : 0
                )
                .animation(.spring(response: 0.32, dampingFraction: 0.8), value: store.isExpanded)
                .animation(.easeInOut(duration: 0.15), value: store.isDropTargeted)
            }
            .frame(
                width: ScreenGeometry.expandedSize.width,
                height: ScreenGeometry.expandedSize.height,
                alignment: .top
            )
        }
    }

    private func glowLevel(at date: Date) -> Double {
        guard store.hasAnyContent else { return 0 }
        let activeDuration = max(0.2, settings.glowDuration / max(0.25, settings.glowSpeed))
        let cycle = activeDuration + max(0.0, settings.glowDelay)
        let phase = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: cycle)
        guard phase <= activeDuration else { return 0 }
        return 0.5 - 0.5 * cos((phase / activeDuration) * 2.0 * .pi)
    }

    private func edgeBorderColor(glowStrength: Double) -> Color {
        if store.isDropTargeted {
            return settings.glowColor
        }
        if store.hasAnyContent {
            return settings.glowColor.opacity(settings.glowOpacity * (0.3 + 0.7 * glowStrength))
        }
        return Color.white.opacity(store.isExpanded ? 0.14 : 0)
    }

    private func edgeBorderWidth(glowStrength: Double) -> CGFloat {
        if store.isDropTargeted {
            return 2
        }
        if store.hasAnyContent {
            return 1.2 + 1.2 * glowStrength
        }
        return 1
    }

    @ViewBuilder
    private func expandedContent(topInset: CGFloat) -> some View {
        VStack(spacing: 8) {
            Spacer()
                .frame(height: max(12, topInset))

            tabHeader

            if store.activeTab == .files {
                if store.items.isEmpty {
                    filesEmptyStateView
                } else {
                    shelfItemsView
                }
            } else {
                notesTabView
            }
        }
        .padding(.bottom, 10)
    }

    private var tabHeader: some View {
        HStack(spacing: 8) {
            ForEach(ShelfTab.allCases, id: \.self) { tab in
                let isSelected = store.activeTab == tab
                let count = tab == .files ? store.items.count : store.notes.count
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        store.activeTab = tab
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: tab == .files ? "folder.fill" : "note.text")
                            .font(.system(size: 10))
                        Text("\(tab.rawValue)\(count > 0 ? " (\(count))" : "")")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(isSelected ? .white : .white.opacity(0.6))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(isSelected ? Color.accentColor.opacity(0.85) : Color.white.opacity(0.08))
                    )
                }
                .buttonStyle(.plain)
            }

            Spacer()

            if store.activeTab == .notes {
                Button {
                    store.pasteNoteFromClipboard()
                } label: {
                    Label("Paste", systemImage: "doc.on.clipboard")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.88))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.1), in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    store.isEditingNote.toggle()
                    if !store.isEditingNote {
                        noteDraft.text = ""
                    }
                } label: {
                    Image(systemName: store.isEditingNote ? "xmark" : "plus")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white.opacity(0.9))
                        .frame(width: 22, height: 22)
                        .background(Color.white.opacity(0.12), in: Circle())
                }
                .buttonStyle(.plain)
            }

            if settings.showClearAllButton && store.hasAnyContent {
                Button {
                    confirmAndClearAll()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 22, height: 22)
                        .background(Color.red.opacity(0.35), in: Circle())
                }
                .buttonStyle(.plain)
                .help("Remove all items from notch")
            }

            Button(action: onOpenSettings) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(width: 22, height: 22)
                    .background(Color.white.opacity(0.12), in: Circle())
            }
            .buttonStyle(.plain)
            .help("Settings")
        }
        .padding(.horizontal, 16)
    }

    private var filesEmptyStateView: some View {
        VStack(spacing: 5) {
            Image(systemName: store.isDropTargeted ? "arrow.down.circle.fill" : "tray.and.arrow.down")
                .font(.system(size: 22))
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
                .padding(.vertical, 2)
        }
    }

    private var shelfItemsView: some View {
        ZStack {
            VStack(spacing: 4) {
                if settings.groupFilesByType, let expandedCategory = store.expandedGroupCategory {
                    HStack(spacing: 6) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                store.expandedGroupCategory = nil
                            }
                        } label: {
                            Label("All Groups", systemImage: "chevron.left")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.85))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.white.opacity(0.12), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Label(expandedCategory.rawValue, systemImage: expandedCategory.symbolName)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.white.opacity(0.7))

                        Spacer()
                    }
                    .padding(.horizontal, 16)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        if settings.groupFilesByType {
                            if let expandedCategory = store.expandedGroupCategory {
                                ForEach(store.items.filter { $0.category == expandedCategory }) { item in
                                    itemCard(for: item)
                                }
                            } else {
                                ForEach(groupedCategories, id: \.category) { group in
                                    if group.items.count > 1 {
                                        ShelfGroupCard(
                                            category: group.category,
                                            items: group.items,
                                            onExpand: {
                                                withAnimation(.easeInOut(duration: 0.15)) {
                                                    store.expandedGroupCategory = group.category
                                                }
                                            }
                                        )
                                    } else if let single = group.items.first {
                                        itemCard(for: single)
                                    }
                                }
                            }
                        } else {
                            ForEach(store.items) { item in
                                itemCard(for: item)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 4)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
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

    private var groupedCategories: [(category: ShelfFileCategory, items: [ShelfItem])] {
        let grouped = Dictionary(grouping: store.items, by: \.category)
        return ShelfFileCategory.allCases.compactMap { category in
            guard let items = grouped[category], !items.isEmpty else { return nil }
            return (category: category, items: items)
        }
    }

    private func itemCard(for item: ShelfItem) -> some View {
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

    @ViewBuilder
    private var notesTabView: some View {
        if store.isEditingNote {
            HStack(spacing: 8) {
                TextField("Type a quick note...", text: $noteDraft.text)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit {
                        commitNote()
                    }

                Button("Save") {
                    commitNote()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(noteDraft.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if store.notes.isEmpty {
            VStack(spacing: 5) {
                Image(systemName: "note.text.badge.plus")
                    .font(.system(size: 22))
                    .foregroundStyle(.white.opacity(0.68))
                Text("No text notes yet")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.8))
                Text("Click Paste, +, or drag selected text onto the notch")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.48))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 16)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(store.notes) { note in
                        TextNoteCard(
                            note: note,
                            onCopy: {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(note.text, forType: .string)
                            },
                            onRemove: {
                                store.removeNote(id: note.id)
                            },
                            onDragStarted: {
                                store.isDraggingOut = true
                            },
                            onDragCompleted: { operation in
                                store.isDraggingOut = false
                                if store.autoRemoveOnDragOut, !operation.isEmpty {
                                    store.removeNote(id: note.id)
                                }
                            }
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func commitNote() {
        let text = noteDraft.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        store.addNote(text)
        noteDraft.text = ""
        store.isEditingNote = false
    }

    private func confirmAndClearAll() {
        let alert = NSAlert()
        alert.messageText = "Remove everything from NotchShelf?"
        alert.informativeText = "This will remove all files, folders, and notes from the notch."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Remove All")
        alert.addButton(withTitle: "Cancel")

        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            store.clearAll()
        }
    }
}

@MainActor
private final class NoteDraftModel: ObservableObject {
    @Published var text: String = ""
}
