//
//  Recipe.swift
//  Coffee Recipe
//

import Foundation
import SwiftData

@Model
final class Recipe {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    /// Beans, in grams.
    var dose: Double = 0
    /// The grind level, as text since grinders use different scales.
    /// Recipes used to have a range; `grindHigh` now repeats `grindLow`, so older
    /// versions still show a sensible value. Old ranges are kept until the recipe is edited.
    var grindLow: String = ""
    var grindHigh: String = ""

    /// Espresso only: the drink's weight, in grams.
    var yieldGrams: Double?
    /// Espresso only.
    var targetShotSeconds: Int?
    /// Drip only. Always saved in Celsius and shown in the device's unit.
    var waterTemperatureCelsius: Double?
    var notes: String = ""

    var bean: Bean?
    var grinder: Grinder?
    var tool: Tool?

    /// Drip only. Bloom is position 0, pours are 1 and up.
    @Relationship(deleteRule: .cascade, inverse: \PourStep.recipe)
    var pours: [PourStep]? = []

    /// "14", or "13 – 15" for a recipe saved with a range before it became one value.
    var grindText: String {
        let high = grindHigh.trimmingCharacters(in: .whitespaces)
        return high.isEmpty || high == grindLow ? grindLow : "\(grindLow) \u{2013} \(high)"
    }

    /// True for a recipe still holding an old range, such as 13 to 15.
    var hasGrindRange: Bool { grindText != grindLow }

    init(uuid: UUID = UUID(), createdAt: Date = Date(), updatedAt: Date = Date()) {
        self.uuid = uuid
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// SwiftData does not keep the order of linked lists, so steps are sorted by position.
    /// A recipe can hold two steps at one position after syncing (see `PourStep.onePerPosition`);
    /// only one shows until the duplicate merge deletes the other.
    var sortedPours: [PourStep] {
        PourStep.onePerPosition((pours ?? []).filter(\.isAlive))
    }

    /// Total water across all steps, in grams.
    var totalWater: Double {
        sortedPours.reduce(0) { $0 + $1.grams }
    }

    /// The brew ratio's second number, as in 1:16. Nil when the numbers it needs are missing.
    func ratio(for mode: BrewMode) -> Double? {
        guard dose > 0 else { return nil }
        switch mode {
        case .espresso:
            guard let yieldGrams, yieldGrams > 0 else { return nil }
            return yieldGrams / dose
        case .drip:
            let water = totalWater
            guard water > 0 else { return nil }
            return water / dose
        }
    }
}

@Model
final class PourStep {
    var uuid: UUID = UUID()
    var position: Int = 0
    var grams: Double = 0
    var seconds: Int = 0

    var recipe: Recipe?

    init(position: Int, grams: Double, seconds: Int) {
        self.position = position
        self.grams = grams
        self.seconds = seconds
    }

    /// One step for each position, sorted by position.
    ///
    /// A drip recipe can end up with two steps at the same position, such as two blooms.
    /// Saving a recipe replaces all of its steps, so when two devices save it before syncing,
    /// iCloud keeps both new sets. Every device must keep the same step, so the lowest id wins.
    static func onePerPosition(_ steps: [PourStep]) -> [PourStep] {
        Dictionary(grouping: steps, by: \.position).values
            .compactMap { $0.min { $0.uuid.uuidString < $1.uuid.uuidString } }
            .sorted { $0.position < $1.position }
    }

    var title: String { Self.title(for: position) }

    /// "Bloom" for position 0, then "1st Pour", "2nd Pour", …
    static func title(for position: Int) -> String {
        position == 0 ? "Bloom" : "\(ordinal(position)) Pour"
    }

    /// 1 → "1st", 2 → "2nd", 11 → "11th", 22 → "22nd".
    static func ordinal(_ number: Int) -> String {
        let suffix: String
        switch (number % 10, number % 100) {
        case (_, 11...13): suffix = "th"
        case (1, _): suffix = "st"
        case (2, _): suffix = "nd"
        case (3, _): suffix = "rd"
        default: suffix = "th"
        }
        return "\(number)\(suffix)"
    }

    /// Used in "Tap the screen to start your …".
    var promptName: String {
        switch position {
        case 0: return "bloom"
        case 1: return "first pour"
        case 2: return "second pour"
        case 3: return "third pour"
        case 4: return "fourth pour"
        case 5: return "fifth pour"
        default: return "\(Self.ordinal(position)) pour"
        }
    }

    /// The timer's heading, such as "First pour".
    var timerName: String {
        promptName.prefix(1).uppercased() + promptName.dropFirst()
    }
}

/// Every model the app stores.
enum CoffeeSchema {
    static let models: [any PersistentModel.Type] = [
        Grinder.self, Tool.self, Roastery.self, Bean.self, Recipe.self, PourStep.self
    ]
}
