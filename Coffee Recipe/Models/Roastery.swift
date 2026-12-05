//
//  Roastery.swift
//  Coffee Recipe
//

import Foundation
import SwiftData

@Model
final class Roastery: NamedModel {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var name: String = ""
    /// Unused since beans are shared by both modes. Kept so older data and backups still read.
    var modeRaw: String = BrewMode.espresso.rawValue

    /// Deleting a roastery deletes its beans, and with them their recipes.
    @Relationship(deleteRule: .cascade, inverse: \Bean.roastery)
    var beans: [Bean]? = []

    init(uuid: UUID = UUID(), name: String, mode: BrewMode = .espresso, createdAt: Date = Date()) {
        self.uuid = uuid
        self.name = name
        self.modeRaw = mode.rawValue
        self.createdAt = createdAt
    }

    var sortedBeans: [Bean] {
        (beans ?? []).filter(\.isAlive).sorted { $0.name < $1.name }
    }
}
