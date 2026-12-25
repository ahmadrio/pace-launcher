import PACELauncherCore
import Observation
import SwiftUI

/// The fields being edited, plus the snippet they came from (nil = new).
@Observable
final class SnippetDraft {
    let original: Snippet?
    var name: String
    var keyword: String
    var content: String
    /// Set after the first click on Delete.
    var deleteArmed = false
    /// Keywords of the other snippets, for the clash warning.
    var otherKeywords: [String] = []

    /// Immediate auto-expand means a keyword that starts another one
    /// shadows it; say so while editing.
    var keywordClash: String? {
        let keyword = keyword.trimmingCharacters(in: .whitespaces)
        guard !keyword.isEmpty else { return nil }
        if otherKeywords.contains(keyword) { return "Another snippet already uses “\(keyword)”." }
        if let longer = otherKeywords.first(where: { $0.hasPrefix(keyword) }) {
            return "“\(keyword)” will expand before “\(longer)” can be typed."
        }
        if let shorter = otherKeywords.first(where: { keyword.hasPrefix($0) }) {
            return "“\(shorter)” will expand before “\(keyword)” can be typed."
        }
        return nil
    }

    init(_ snippet: Snippet?) {
        original = snippet
        name = snippet?.name ?? ""
        keyword = snippet?.keyword ?? ""
        content = snippet?.content ?? ""
    }

    var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// The snippet to store: same id and creation date when editing.
    func snippet(now: Date = .now) -> Snippet {
        let keyword = keyword.trimmingCharacters(in: .whitespaces)
        return Snippet(
            id: original?.id ?? UUID(),
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            keyword: keyword.isEmpty ? nil : keyword,
            content: content,
            createdAt: original?.createdAt ?? now,
            updatedAt: now
        )
    }
}

struct SnippetEditorView: View {
    let draft: SnippetDraft
    let save: () -> Void
    let cancel: () -> Void
    let delete: () -> Void

    private enum Field { case name, keyword, content }
    @FocusState private var focus: Field?

    var body: some View {
        @Bindable var draft = draft
        VStack(spacing: 0) {
            Form {
                Section {
                    TextField("Name", text: $draft.name, prompt: Text("Office address"))
                        .focused($focus, equals: .name)
                    TextField("Keyword", text: $draft.keyword, prompt: Text(";addr (optional)"))
                        .focused($focus, equals: .keyword)
                    if let clash = draft.keywordClash {
                        Label(clash, systemImage: "exclamationmark.triangle")
                            .font(.system(size: 11))
                            .foregroundStyle(.orange)
                    }
                }
                Section {
                    TextEditor(text: $draft.content)
                        .font(.system(size: 13))
                        .focused($focus, equals: .content)
                        .scrollContentBackground(.hidden)
                        .frame(height: 130)
                        .accessibilityLabel("Content")
                } header: {
                    Text("Content")
                } footer: {
                    Text("Placeholders: {date} {time} {datetime} {clipboard}")
                        .sectionFooter()
                }
            }
            .formStyle(.grouped)

            HStack(spacing: 8) {
                if draft.original != nil {
                    Button(draft.deleteArmed ? "Click again to delete" : "Delete", role: .destructive, action: delete)
                        .buttonStyle(.glass)
                        .tint(nil)
                }
                Spacer()
                Button("Cancel", action: cancel)
                    .keyboardShortcut(.cancelAction)
                    .buttonStyle(.glass)
                    // The theme's tint would colour the glass: only Save has it.
                    .tint(nil)
                Button("Save", action: save)
                    .keyboardShortcut("s", modifiers: .command)
                    .disabled(!draft.canSave)
                    .buttonStyle(.glassProminent)
            }
            .controlSize(.large)
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .frame(width: 480, height: 440)
        .onAppear { focus = .name }
    }
}
