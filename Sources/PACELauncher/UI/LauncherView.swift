import AppKit
import SwiftUI

struct LauncherView: View {
    let model: LauncherModel

    var body: some View {
        VStack(spacing: 0) {
            SearchBar(model: model)
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Footer(model: model)
        }
    }

    @ViewBuilder private var content: some View {
        if let content = model.customContent[model.mode] {
            content()
        } else if let preview = model.handlers[model.mode]?.preview, !model.results.isEmpty {
            HStack(spacing: 0) {
                ResultList(model: model)
                    .frame(width: 320)
                Group {
                    if let selected = model.selected, let view = preview(selected) {
                        view
                    } else {
                        Color.clear
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.quinary, in: .rect(cornerRadius: Surface.cardRadius))
                .clipShape(.rect(cornerRadius: Surface.cardRadius))
                .padding(.trailing, Surface.inset)
            }
        } else {
            ResultList(model: model)
        }
    }
}

private struct SearchBar: View {
    let model: LauncherModel
    @Environment(ThemeController.self) private var theme

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.secondary)
            if model.mode != .root {
                Text(model.mode.title)
                    .font(.system(size: 12, weight: .medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(theme.accentColor.opacity(0.3), in: .capsule)
            }
            SearchField(model: model, placeholder: model.mode.placeholder)
        }
        .padding(.horizontal, 22)
        .frame(height: 62)
    }
}

private struct ResultList: View {
    let model: LauncherModel

    private var emptyMessage: String {
        switch (model.mode, model.query.isEmpty) {
        case (.root, true): "Start typing to search"
        case (.clipboard, true): "Nothing copied yet"
        case (.snippets, true): "No snippets yet. Press ⌘N to create one."
        case (.notes, true): "No notes yet"
        case (.chatHistory, true): "No saved chats yet"
        case (.emoji, true): ""
        case (.translate, true), (.ai, true), (.scriptOutput, _), (.scriptArguments, _), (.quicklink, _): ""
        case (_, false): "No results for “\(model.query)”"
        }
    }

    /// The row's section, when it starts a new one.
    private func heading(at index: Int) -> String? {
        guard let section = model.results[index].section else { return nil }
        return index > 0 && model.results[index - 1].section == section ? nil : section
    }

    var body: some View {
        if model.results.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: model.query.isEmpty ? "command" : "questionmark.circle")
                    .font(.system(size: 28))
                    .foregroundStyle(.tertiary)
                Text(emptyMessage)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(Array(model.results.enumerated()), id: \.element.id) { index, result in
                            // Heading and row scroll as one, so moving back up to
                            // the first row of a section shows its heading too.
                            VStack(spacing: 2) {
                                if let section = heading(at: index) {
                                    Text(section)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(.secondary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.horizontal, 10)
                                        .padding(.top, index == 0 ? 0 : 10)
                                }
                                ResultRow(result: result, isSelected: index == model.selectedIndex)
                                    .contentShape(.rect)
                                    .onTapGesture {
                                        model.select(index: index)
                                        // The second click of a double-click is not a
                                        // second press: it must not confirm Empty Trash,
                                        // Restart, Shut Down or Log Out.
                                        guard NSApp.currentEvent?.isRepeatedClick != true else { return }
                                        model.performSelected()
                                    }
                            }
                            .id(result.id)
                        }
                    }
                    .padding(.horizontal, Surface.inset)
                }
                .scrollIndicators(.never)
                .fadingScrollEdges()
                .onChange(of: model.selectedIndex) { _, index in
                    guard model.results.indices.contains(index) else { return }
                    proxy.scrollTo(model.results[index].id)
                }
            }
        }
    }
}

private struct Footer: View {
    let model: LauncherModel

    var body: some View {
        HStack(spacing: 16) {
            if let notice = model.notice {
                // The hints keep their size; a notice too long for one line
                // takes two rather than being cut ("delete all chats").
                Label(notice, systemImage: "info.circle")
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            } else {
                Text(model.mode.title).foregroundStyle(.secondary)
            }
            Spacer()
            if let submitTitle = model.submitTitle, !submitTitle.isEmpty {
                KeyHint(key: "↩", label: submitTitle)
            }
            ForEach(Array(model.availableActions.prefix(2).enumerated()), id: \.offset) { _, action in
                KeyHint(key: action.shortcut.display, label: action.title)
            }
            // Navigate makes room for a notice, which matters more then.
            if !model.results.isEmpty, model.notice == nil {
                KeyHint(key: "↑↓", label: "Navigate")
            }
            KeyHint(key: "esc", label: model.mode == .root ? "Close" : "Back")
        }
        .font(.system(size: 12))
        .padding(.horizontal, 20)
        .frame(height: 40)
    }
}

private struct KeyHint: View {
    let key: String
    let label: String

    var body: some View {
        HStack(spacing: 6) {
            Text(label).foregroundStyle(.secondary).lineLimit(1)
            Keycap(key: key)
        }
        .fixedSize()
    }
}
