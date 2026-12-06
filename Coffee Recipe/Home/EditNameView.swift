//
//  EditNameView.swift
//  Coffee Recipe
//
//  Adds or renames a grinder, tool, or roastery.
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
    @State private var showWarning = false

    private var isEditMode: Bool { !initialName.isEmpty }

    enum Outcome: Equatable {
        /// The name is the same as before: close without saving.
        case unchanged
        /// Another item has this name: show the warning.
        case duplicate
        case save
    }

    /// What Save does with the typed name.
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

                    Button(isEditMode ? "Save" : "Add") {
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

                if showWarning {
                    Text(duplicateMessage)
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
            }
        }
        .onAppear {
            name = initialName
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
