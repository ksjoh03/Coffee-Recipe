//
//  EditNameView.swift
//  Coffee Recipe
//
//  Adds or renames a grinder or tool. Renames save on their own.
//

import SwiftUI

struct EditNameView: View {

    @Environment(\.dismiss) private var dismiss

    let title: String
    let placeholder: String
    let initialName: String
    let limit: Int
    let duplicateMessage: String
    let isDuplicate: (String) -> Bool
    /// Returns true when the change was saved.
    let onSave: (String) -> Bool

    @State private var name = ""
    /// The name as last saved, so an autosave only runs when it changed.
    @State private var savedName = ""
    @State private var showWarning = false
    @State private var savedCount = 0

    private var isEditMode: Bool { !initialName.isEmpty }

    enum Outcome: Equatable {
        /// The name is the same as before: close without saving.
        case unchanged
        /// Another item has this name: show the warning.
        case duplicate
        case save
    }

    /// What saving does with the typed name, compared with the name as last saved.
    static func outcome(name: String, initialName: String, isDuplicate: (String) -> Bool) -> Outcome {
        if CoffeeModel.cleanName(name) == CoffeeModel.cleanName(initialName) {
            return .unchanged
        }
        return isDuplicate(name) ? .duplicate : .save
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading) {
                HStack {
                    TextField(placeholder, text: $name)
                        .textBox()
                        .onChange(of: name) { _, newValue in
                            name = TextHelper.limitChars(newValue, limit: limit)
                            showWarning = false
                        }

                    if !isEditMode {
                        Button("Add") {
                            switch Self.outcome(name: name, initialName: initialName, isDuplicate: isDuplicate) {
                            case .unchanged:
                                dismiss()
                            case .duplicate:
                                showWarning = true
                            case .save:
                                if onSave(name) {
                                    dismiss()
                                }
                            }
                        }
                        .buttonStyle(.action())
                        .disabled(TextHelper.isBlank(name))
                    }
                }

                if showWarning {
                    Text(isEditMode ? "\(duplicateMessage) \(AutoSave.keptNote)" : duplicateMessage)
                        .font(.featuredText)
                        .foregroundStyle(.red)
                } else if isEditMode && TextHelper.isBlank(name) {
                    Text("Enter a name. \(AutoSave.keptNote)")
                        .font(.featuredText)
                        .foregroundStyle(.red)
                }

                Spacer()
            }
            .sheetMargins()
            .padding(.top, 8)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    ToolbarCloseButton()
                }
                if isEditMode {
                    SavedNoteToolbarItem(count: savedCount)
                }
            }
        }
        .onAppear {
            name = initialName
            savedName = initialName
        }
        .task(id: name) {
            guard isEditMode else { return }
            try? await Task.sleep(for: AutoSave.pause)
            guard !Task.isCancelled else { return }
            autosave()
        }
        // Closing right after typing still keeps the change.
        .onDisappear {
            if isEditMode { autosave() }
        }
    }

    /// Saves a rename when the name is filled in, changed, and not taken.
    private func autosave() {
        guard !TextHelper.isBlank(name) else { return }
        switch Self.outcome(name: name, initialName: savedName, isDuplicate: isDuplicate) {
        case .unchanged:
            break
        case .duplicate:
            showWarning = true
        case .save:
            if onSave(name) {
                savedName = name
                savedCount += 1
            }
        }
    }
}

#Preview {
    EditNameView(
        title: "Add Grinder",
        placeholder: "Grinder name",
        initialName: "",
        limit: 60,
        duplicateMessage: "You already have a grinder with this name.",
        isDuplicate: { _ in false },
        onSave: { _ in true }
    )
}
