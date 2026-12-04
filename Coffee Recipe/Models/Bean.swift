//
//  Bean.swift
//  Coffee Recipe
//

import Foundation
import SwiftData

@Model
final class Bean {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var name: String = ""
    /// The name of a color in the asset catalog, such as "Dark Red".
    var colorName: String = ""
    var roastDate: Date?

    var roastery: Roastery?

    /// Deleting a bean deletes its recipes.
    @Relationship(deleteRule: .cascade, inverse: \Recipe.bean)
    var recipes: [Recipe]? = []

    init(uuid: UUID = UUID(), name: String, colorName: String, roastDate: Date? = nil, createdAt: Date = Date()) {
        self.uuid = uuid
        self.name = name
        self.colorName = colorName
        self.roastDate = roastDate
        self.createdAt = createdAt
    }

    /// The recipe for a grinder and tool. If sync left more than one, the most recently edited wins.
    func recipe(grinder: Grinder?, tool: Tool?) -> Recipe? {
        guard let grinder, let tool, grinder.isAlive, tool.isAlive else { return nil }
        return (recipes ?? [])
            .filter(\.isAlive)
            .filter { $0.grinder?.uuid == grinder.uuid && $0.tool?.uuid == tool.uuid }
            .max { $0.updatedAt < $1.updatedAt }
    }

    /// Whole days since the roast date, counted by calendar day. Nil when there is no roast date.
    func daysSinceRoast(now: Date = Date(), calendar: Calendar = .current) -> Int? {
        guard let roastDate else { return nil }
        let start = calendar.startOfDay(for: roastDate)
        let end = calendar.startOfDay(for: now)
        return calendar.dateComponents([.day], from: start, to: end).day
    }

    /// Text for the bean card, such as "12 days since roast".
    func roastAgeText(now: Date = Date(), calendar: Calendar = .current) -> String? {
        guard let days = daysSinceRoast(now: now, calendar: calendar) else { return nil }
        switch days {
        case ..<1: return "Roasted today"
        case 1: return "1 day since roast"
        default: return "\(days) days since roast"
        }
    }
}
