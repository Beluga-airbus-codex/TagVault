import SwiftUI

struct RenameTagSheet: View {
    let tag: SavedTag
    let onRename: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @FocusState private var isFieldFocused: Bool

    init(tag: SavedTag, onRename: @escaping (String) -> Void) {
        self.tag = tag
        self.onRename = onRename
        _name = State(initialValue: tag.name)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Новое название")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)

                TextField("Введите название", text: $name)
                    .textInputAutocapitalization(.sentences)
                    .submitLabel(.done)
                    .focused($isFieldFocused)
                    .onSubmit {
                        commit()
                    }
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(AppTheme.surface)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(AppTheme.border, lineWidth: 1)
                    )

                Spacer()
            }
            .padding(20)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Переименовать")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") {
                        commit()
                    }
                    .fontWeight(.semibold)
                    .disabled(trimmedName.isEmpty)
                }
            }
        }
        .presentationDetents([.height(230)])
        .presentationDragIndicator(.visible)
        .onAppear {
            isFieldFocused = true
        }
    }

    private func commit() {
        guard !trimmedName.isEmpty else { return }
        onRename(trimmedName)
        dismiss()
    }
}
