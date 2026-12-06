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
    var sortedPours: [PourStep] {
        (pours ?? []).filter(\.isAlive).sorted { $0.position < $1.position }
    }

    /// Total water across all steps, in grams.
    var totalWater: Double {
        (pours ?? []).reduce(0) { $0 + $1.grams }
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

    var title: String {
        switch position {
        case 0: return "Bloom"
        case 1: return "1st Pour"
        case 2: return "2nd Pour"
        case 3: return "3rd Pour"
        default: return "\(position)th Pour"
        }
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
        default: return "\(position)th pour"
        }
    }
}

/// Every model the app stores.
enum CoffeeSchema {
    static let models: [any PersistentModel.Type] = [
        Grinder.self, Tool.self, Roastery.self, Bean.self, Recipe.self, PourStep.self
    ]
}
