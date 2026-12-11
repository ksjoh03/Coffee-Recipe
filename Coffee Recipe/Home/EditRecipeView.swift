//
//  EditRecipeView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/27/25.
//

import SwiftUI

struct EditRecipeView: View {

    @Environment(CoffeeModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    let bean: Bean
    let mode: BrewMode
    let grinder: Grinder
    let tool: Tool
    /// Nil when adding a new recipe.
    let recipe: Recipe?

    @State private var form = RecipeForm()
    @State private var showDeleteConfirmation = false
    /// The recipe as last saved, so an autosave only runs when something changed.
    @State private var savedDraft: RecipeDraft?
    @State private var savedCount = 0
    /// Set once the recipe is deleted, so closing the sheet doesn't try to save it.
    @State private var deleted = false

    private var isEditMode: Bool { recipe != nil }

    var body: some View {
        let check = form.validate(mode: mode)

        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    // At the top, so it's seen while the change can't be saved.
                    if let message = statusMessage(check) {
                        Text(message)
                            .font(.featuredText)
                            .foregroundStyle(.red)
                            .padding(.bottom, 10)
                    }

                    HStack(alignment: .bottom, spacing: 8) {
                        numberField("Beans:", text: $form.dose, unit: "g", limit: 4, keyboard: .decimalPad)
                        Spacer(minLength: 4)
                        if isEditMode {
                            deleteButton
                        } else {
                            addButton(check)
                        }
                    }
                    .padding(.bottom, 20)

                    Text("Grind Level:")
                        .font(.smallHeading)
                        .foregroundStyle(.primary)
                        .padding(.bottom, 5)
                        .accessibilityHidden(true)

                    limitedField($form.grind, label: "Grind level", limit: 5, keyboard: .decimalPad)
                        .padding(.bottom, form.oldGrindRange == nil ? 20 : 6)

                    if let oldGrindRange = form.oldGrindRange {
                        Text("Was \(oldGrindRange). Changing anything here keeps just this one value.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.bottom, 20)
                    }

                    if mode == .espresso {
                        HStack {
                            numberField("Extraction:", text: $form.yieldGrams, unit: "g", limit: 4, keyboard: .decimalPad)
                                .padding(.trailing, 40)
                            numberField("Shot Time:", text: $form.shotTime, unit: "s", limit: 3, keyboard: .numberPad)
                        }
                        .padding(.bottom, 20)
                    }
                    else {
                        numberField("Water Temperature:", text: $form.temperature, unit: TemperatureText.unitSymbol, limit: 5, keyboard: .decimalPad)
                            .padding(.bottom, 20)

                        ForEach(form.rows.indices, id: \.self) { index in
                            HStack {
                                numberField(RecipeForm.rowTitle(index), text: $form.rows[index].grams, unit: "g", limit: 4, keyboard: .decimalPad)
                                    .padding(.trailing, 40)
                                numberField("Time:", label: "\(RecipeForm.rowTitle(index).dropLast()) time", text: $form.rows[index].seconds, unit: "s", limit: 3, keyboard: .numberPad)
                            }
                            .padding(.bottom, index == form.rows.count - 1 ? 20 : 10)
                        }
                    }

                    Text("Notes:")
                        .font(.smallHeading)
                        .foregroundStyle(.primary)
                        .padding(.bottom, 5)

                    TextField("Optional", text: $form.notes, axis: .vertical)
                        .lineLimit(3...6)
                        .textBox()
                        .accessibilityLabel("Notes")
                        .onChange(of: form.notes) { _, newValue in
                            form.notes = TextHelper.limitChars(newValue, limit: 500)
                        }
                        .padding(.bottom, 20)
                }
                .sheetMargins()
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(isEditMode ? "Edit Recipe" : "Add Recipe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    ToolbarCloseButton()
                }
                if isEditMode {
                    SavedNoteToolbarItem(count: savedCount)
                }
                // Number keyboards have no return key, so add a way to close them.
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    }
                }
            }
        }
        .onAppear(perform: load)
        .task(id: form) {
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

    // MARK: - Buttons

    private func addButton(_ check: (draft: RecipeDraft?, message: String?)) -> some View {
        Button("Add") {
            if let draft = check.draft,
               model.saveRecipe(draft, editing: nil, bean: bean, grinder: grinder, tool: tool) != nil {
                dismiss()
            }
        }
        .buttonStyle(.action())
        .disabled(check.draft == nil)
    }

    private var deleteButton: some View {
        Button("Delete") {
            showDeleteConfirmation = true
        }
        .buttonStyle(.action(.destructive))
        // On the button, so iOS 26 and later open it from here, not mid-screen.
        .confirmationDialog("Delete this recipe?", isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
            Button("Delete Recipe", role: .destructive) {
                if let recipe, model.delete(recipe) {
                    deleted = true
                    dismiss()
                }
            }
        }
    }

    // MARK: - Saving

    /// What needs fixing. While editing, it also says the last saved version is kept,
    /// and a required field left empty gets a message too, since nothing else would show.
    private func statusMessage(_ check: (draft: RecipeDraft?, message: String?)) -> String? {
        guard isEditMode else { return check.message }
        if let message = check.message {
            return "\(message) \(AutoSave.keptNote)"
        }
        return check.draft == nil ? "Fill in every required field. \(AutoSave.keptNote)" : nil
    }

    /// Saves the recipe when the form is valid and differs from what was last saved.
    private func autosave() {
        guard let recipe, !deleted, let draft = form.validate(mode: mode).draft, draft != savedDraft else { return }
        if model.saveRecipe(draft, editing: recipe, bean: bean, grinder: grinder, tool: tool) != nil {
            savedDraft = draft
            savedCount += 1
            // The old range is gone now that the recipe was saved with one value.
            form.oldGrindRange = nil
        }
    }

    // MARK: - Fields

    /// `label` names the field for VoiceOver and UI tests; it defaults to the title without its colon.
    private func numberField(_ title: String, label: String? = nil, text: Binding<String>, unit: String, limit: Int, keyboard: UIKeyboardType) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.smallHeading)
                .foregroundStyle(.primary)
                .padding(.bottom, 5)
                .accessibilityHidden(true)

            HStack {
                limitedField(text, label: label ?? String(title.dropLast()), limit: limit, keyboard: keyboard)
                Text(unit)
                    .font(.mainText)
            }
        }
    }

    private func limitedField(_ text: Binding<String>, label: String, limit: Int, keyboard: UIKeyboardType) -> some View {
        TextField("", text: text)
            .keyboardType(keyboard)
            .textBox()
            .frame(width: 70)
            .accessibilityLabel(label)
            .accessibilityIdentifier(label)
            .onChange(of: text.wrappedValue) { _, newValue in
                text.wrappedValue = TextHelper.limitChars(newValue, limit: limit)
            }
    }

    // MARK: - Loading

    private func load() {
        if let recipe {
            form = RecipeForm(recipe: recipe)
            savedDraft = form.validate(mode: mode).draft
        }
    }
}
