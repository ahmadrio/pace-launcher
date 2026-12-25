import PACELauncherCore
import SwiftUI

struct NotesView: View {
    let model: NotesModel
    let onTextView: (NSTextView) -> Void

    var body: some View {
        @Bindable var model = model
        MarkdownTextView(text: $model.body, onCreate: onTextView)
            // The text scrolls under the glass toolbar; the scroll view
            // keeps its first line below it.
            .ignoresSafeArea(.container, edges: .top)
            .overlay(alignment: .bottom) {
                if model.deleteArmed {
                    Text("Press ⌃X again to move this note to the Trash")
                        .font(.system(size: 12, weight: .medium))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .glassEffect(in: .capsule)
                        .padding(12)
                }
            }
            .navigationTitle(model.title)
            .toolbar {
                ToolbarItemGroup {
                    Button("All Notes", systemImage: "list.bullet") {
                        model.showingSwitcher.toggle()
                    }
                    .help("All notes (⌘P)")
                    .popover(isPresented: $model.showingSwitcher, arrowEdge: .bottom) {
                        NoteSwitcher(model: model)
                    }
                    Button("New Note", systemImage: "square.and.pencil") {
                        model.createNew()
                    }
                    .help("New note (⌘N)")
                    Button("Delete Note", systemImage: model.deleteArmed ? "trash.fill" : "trash") {
                        model.requestTrashCurrent()
                    }
                    .foregroundStyle(model.deleteArmed ? AnyShapeStyle(.red) : AnyShapeStyle(.primary))
                    .help(model.deleteArmed ? "Click or press ⌃X again to move to Trash" : "Delete note (⌃X)")
                }
            }
    }
}

/// The ⌘P list: every note, filtered by title or content.
/// (The query lives in the model: on this SDK `@State` is a macro whose
/// plugin the Command Line Tools do not ship.)
private struct NoteSwitcher: View {
    let model: NotesModel

    private var matches: [NoteSummary] {
        let query = model.switcherQuery.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return model.summaries }
        return model.summaries.filter {
            $0.title.localizedCaseInsensitiveContains(query) || model.body(of: $0.id).localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        @Bindable var model = model
        VStack(alignment: .leading, spacing: 8) {
            TextField("Search notes", text: $model.switcherQuery)
                .textFieldStyle(.roundedBorder)
            if model.downloadingCount > 0 {
                Label("Downloading \(model.downloadingCount) note(s) from iCloud…", systemImage: "icloud.and.arrow.down")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    ForEach(matches) { note in
                        Button {
                            model.showingSwitcher = false
                            model.open(note.id)
                        } label: {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(note.title).lineLimit(1)
                                Text(note.preview).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .contentShape(.rect)
                            .background(note.id == model.currentID ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(12)
        .frame(width: 280, height: 320)
    }
}
