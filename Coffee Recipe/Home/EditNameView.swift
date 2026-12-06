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
                        if CoffeeModel.cleanName(name) == CoffeeModel.cleanName(initialName) {
                            dismiss()
                        }
                        else if isDuplicate(name) {
                            showWarning = true
                        }
                        else if onSave(name) {
                            dismiss()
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
