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

    private struct PourRow: Equatable {
        var grams = ""
        var seconds = ""
    }

    @State private var dose = ""
    @State private var grind = ""
    /// "13 – 15" when the recipe was saved with a range, before the grind level became one value.
    @State private var oldGrindRange: String?
    @State private var yieldGrams = ""
    @State private var shotTime = ""
    @State private var temperature = ""
    @State private var notes = ""
    /// Row 0 is the bloom; rows 1 and up are pours.
    @State private var rows = Array(repeating: PourRow(), count: 6)
    @State private var showDeleteConfirmation = false

    private var isEditMode: Bool { recipe != nil }

    var body: some View {
        let check = validate()

        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    numberField("Beans:", text: $dose, unit: "g", limit: 4, keyboard: .decimalPad)
                        .padding(.bottom, 20)

                    Text("Grind Level:")
                        .font(.smallHeading)
                        .foregroundStyle(.primary)
                        .padding(.bottom, 5)
                        .accessibilityHidden(true)

                    limitedField($grind, label: "Grind level", limit: 5, keyboard: .decimalPad)
                        .padding(.bottom, oldGrindRange == nil ? 20 : 6)

                    if let oldGrindRange {
                        Text("Was \(oldGrindRange). Saving keeps just this one value.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.bottom, 20)
                    }

                    if mode == .espresso {
                        HStack {
                            numberField("Extraction:", text: $yieldGrams, unit: "g", limit: 4, keyboard: .decimalPad)
                                .padding(.trailing, 40)
                            numberField("Shot Time:", text: $shotTime, unit: "s", limit: 3, keyboard: .numberPad)
                        }
                        .padding(.bottom, 20)
                    }
                    else {
                        numberField("Water Temperature:", text: $temperature, unit: TemperatureText.unitSymbol, limit: 5, keyboard: .decimalPad)
                            .padding(.bottom, 20)

                        ForEach(rows.indices, id: \.self) { index in
                            HStack {
                                numberField(rowTitle(index), text: $rows[index].grams, unit: "g", limit: 4, keyboard: .decimalPad)
                                    .padding(.trailing, 40)
                                numberField("Time:", label: "\(rowTitle(index).dropLast()) time", text: $rows[index].seconds, unit: "s", limit: 3, keyboard: .numberPad)
                            }
                            .padding(.bottom, index == rows.count - 1 ? 20 : 10)
                        }
                    }

                    Text("Notes:")
                        .font(.smallHeading)
                        .foregroundStyle(.primary)
                        .padding(.bottom, 5)

                    TextField("Optional", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                        .textBox()
                        .accessibilityLabel("Notes")
                        .onChange(of: notes) { _, newValue in
                            notes = TextHelper.limitChars(newValue, limit: 500)
                        }
                        .padding(.bottom, 20)

                    if let message = check.message {
                        Text(message)
                            .font(.featuredText)
                            .foregroundStyle(.red)
                            .padding(.bottom, 10)
                    }

                    HStack {
                        Button(isEditMode ? "Save" : "Add") {
                            if let draft = check.draft,
                               model.saveRecipe(draft, editing: recipe, bean: bean, grinder: grinder, tool: tool) != nil {
                                dismiss()
                            }
                        }
                        .buttonStyle(.action())
                        .disabled(check.draft == nil)

                        Spacer()

                        if isEditMode {
                            Button("Delete") {
                                showDeleteConfirmation = true
                            }
                            .buttonStyle(.action(.destructive))
                            // On the button, so iOS 26 and later open it from here, not mid-screen.
                            .confirmationDialog("Delete this recipe?", isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
                                Button("Delete Recipe", role: .destructive) {
                                    if let recipe, model.delete(recipe) {
                                        dismiss()
                                    }
                                }
                            }
                        }
                    }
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
    }

    // MARK: - Fields

    private func rowTitle(_ index: Int) -> String {
        switch index {
        case 0: return "Bloom:"
        case 1: return "1st Pour:"
        case 2: return "2nd Pour:"
        case 3: return "3rd Pour:"
        default: return "\(index)th Pour:"
        }
    }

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

    // MARK: - Loading and checking

    private func load() {
        guard let recipe else { return }
        dose = NumberText.format(recipe.dose)
        grind = recipe.grindLow
        oldGrindRange = recipe.hasGrindRange ? recipe.grindText : nil
        yieldGrams = recipe.yieldGrams.map(NumberText.format) ?? ""
        shotTime = recipe.targetShotSeconds.map(String.init) ?? ""
        temperature = recipe.waterTemperatureCelsius.map { NumberText.format(TemperatureText.displayed(fromCelsius: $0)) } ?? ""
        notes = recipe.notes

        var loaded = Array(repeating: PourRow(), count: 6)
        let steps = recipe.sortedPours
        if let bloom = steps.first(where: { $0.position == 0 }) {
            loaded[0] = PourRow(grams: NumberText.format(bloom.grams), seconds: String(bloom.seconds))
        }
        for (offset, step) in steps.filter({ $0.position > 0 }).enumerated() {
            let index = offset + 1
            if index >= loaded.count { loaded.append(PourRow()) }
            loaded[index] = PourRow(grams: NumberText.format(step.grams), seconds: String(step.seconds))
        }
        rows = loaded
    }

    /// Returns the recipe to save, or a message when something needs fixing.
    /// Required fields that are simply empty disable Save without a message.
    private func validate() -> (draft: RecipeDraft?, message: String?) {
        guard !TextHelper.isBlank(dose) else { return (nil, nil) }
        guard let doseValue = NumberText.double(dose), doseValue > 0 else {
            return (nil, "Enter the beans as a number of grams.")
        }
        guard !TextHelper.isBlank(grind) else { return (nil, nil) }

        var yieldValue: Double?
        var shotSeconds: Int?
        var celsius: Double?
        var pours: [PourDraft] = []

        if mode == .espresso {
            guard !TextHelper.isBlank(yieldGrams) else { return (nil, nil) }
            guard let value = NumberText.double(yieldGrams), value > 0 else {
                return (nil, "Enter the extraction as a number of grams.")
            }
            yieldValue = value

            if !TextHelper.isBlank(shotTime) {
                guard let value = NumberText.wholeNumber(shotTime) else {
                    return (nil, "Enter the shot time in whole seconds.")
                }
                shotSeconds = value
            }
        }
        else {
            if !TextHelper.isBlank(temperature) {
                guard let shown = NumberText.double(temperature) else {
                    return (nil, "Enter the water temperature as a number.")
                }
                let value = TemperatureText.celsius(fromDisplayed: shown)
                guard (0...110).contains(value) else {
                    return (nil, "The water temperature looks too high.")
                }
                celsius = value
            }

            var nextPosition = 1
            for (index, row) in rows.enumerated() {
                let hasGrams = !TextHelper.isBlank(row.grams)
                let hasSeconds = !TextHelper.isBlank(row.seconds)
                if !hasGrams && !hasSeconds { continue }
                guard hasGrams && hasSeconds else {
                    return (nil, "Enter both grams and time for each pour.")
                }
                guard let grams = NumberText.double(row.grams) else {
                    return (nil, "Enter each pour as a number of grams.")
                }
                guard let seconds = NumberText.wholeNumber(row.seconds) else {
                    return (nil, "Enter each time in whole seconds.")
                }
                // Bloom keeps position 0; pours are numbered without gaps.
                let position: Int
                if index == 0 {
                    position = 0
                } else {
                    position = nextPosition
                    nextPosition += 1
                }
                pours.append(PourDraft(position: position, grams: grams, seconds: seconds))
            }
        }

        let draft = RecipeDraft(
            dose: doseValue,
            grind: CoffeeModel.cleanName(grind),
            yieldGrams: yieldValue,
            targetShotSeconds: shotSeconds,
            waterTemperatureCelsius: celsius,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            pours: pours
        )
        return (draft, nil)
    }
}
