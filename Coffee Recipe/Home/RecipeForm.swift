//
//  RecipeForm.swift
//  Coffee Recipe
//
//  The recipe form's fields as typed, and the rules that turn them into a recipe.
//  Kept apart from the view so the rules can be tested.
//

import Foundation

struct RecipeForm: Equatable {

    struct PourRow: Equatable {
        var grams = ""
        var seconds = ""
    }

    /// Rows shown for a new recipe: the bloom and five pours.
    static let startingRows = 6

    var dose = ""
    var grind = ""
    /// "13 – 15" when the recipe was saved with a range, before the grind level became one value.
    var oldGrindRange: String?
    var yieldGrams = ""
    var shotTime = ""
    var temperature = ""
    var notes = ""
    /// Row 0 is the bloom; rows 1 and up are pours.
    var rows = Array(repeating: PourRow(), count: startingRows)

    /// The saved temperature and how it was shown. Saving the shown text unchanged keeps
    /// the saved value: converting the rounded text back would shift it a little each time.
    private var loadedTemperature: (text: String, celsius: Double)?

    init() {}

    /// The form for an existing recipe, with the temperature in the unit shown.
    init(recipe: Recipe, fahrenheit: Bool = TemperatureText.usesFahrenheit) {
        dose = NumberText.format(recipe.dose)
        grind = recipe.grindLow
        oldGrindRange = recipe.hasGrindRange ? recipe.grindText : nil
        yieldGrams = recipe.yieldGrams.map(NumberText.format) ?? ""
        shotTime = recipe.targetShotSeconds.map(String.init) ?? ""
        if let celsius = recipe.waterTemperatureCelsius {
            temperature = NumberText.format(TemperatureText.displayed(fromCelsius: celsius, fahrenheit: fahrenheit))
            loadedTemperature = (temperature, celsius)
        }
        notes = recipe.notes

        let steps = recipe.sortedPours
        if let bloom = steps.first(where: { $0.position == 0 }) {
            rows[0] = PourRow(grams: NumberText.format(bloom.grams), seconds: String(bloom.seconds))
        }
        for (offset, step) in steps.filter({ $0.position > 0 }).enumerated() {
            let index = offset + 1
            if index >= rows.count { rows.append(PourRow()) }
            rows[index] = PourRow(grams: NumberText.format(step.grams), seconds: String(step.seconds))
        }
    }

    static func == (a: RecipeForm, b: RecipeForm) -> Bool {
        a.dose == b.dose && a.grind == b.grind && a.oldGrindRange == b.oldGrindRange
            && a.yieldGrams == b.yieldGrams && a.shotTime == b.shotTime && a.temperature == b.temperature
            && a.notes == b.notes && a.rows == b.rows
            && a.loadedTemperature?.text == b.loadedTemperature?.text
            && a.loadedTemperature?.celsius == b.loadedTemperature?.celsius
    }

    /// "Bloom:", "1st Pour:", …
    static func rowTitle(_ index: Int) -> String {
        PourStep.title(for: index) + ":"
    }

    /// Returns the recipe to save, or a message when something needs fixing.
    /// Required fields that are simply empty give neither, which keeps Save off without a message.
    func validate(mode: BrewMode, fahrenheit: Bool = TemperatureText.usesFahrenheit) -> (draft: RecipeDraft?, message: String?) {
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
            if let loadedTemperature, temperature == loadedTemperature.text {
                celsius = loadedTemperature.celsius
            } else if !TextHelper.isBlank(temperature) {
                guard let shown = NumberText.double(temperature) else {
                    return (nil, "Enter the water temperature as a number.")
                }
                let value = TemperatureText.celsius(fromDisplayed: shown, fahrenheit: fahrenheit)
                guard value >= 0 else {
                    return (nil, "The water temperature looks too low.")
                }
                guard value <= 110 else {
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
