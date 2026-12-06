//
//  Equipment.swift
//  Coffee Recipe
//

import Foundation
import SwiftData

/// A model with a stable id and a user-visible name, such as a grinder, tool, or roastery.
extension PersistentModel {
    /// False once the item has been deleted. Screens can briefly hold deleted items
    /// after an import or merge, and reading their fields would crash.
    var isAlive: Bool {
        modelContext != nil && !isDeleted
    }
}

protocol NamedModel: PersistentModel {
    var uuid: UUID { get }
    var createdAt: Date { get }
    var name: String { get set }
    var modeRaw: String { get }
}

extension NamedModel {
    var mode: BrewMode { BrewMode(rawValue: modeRaw) ?? .espresso }
}

// iCloud sync rules: every stored property has a default value, every link is
// optional and has an inverse, and there are no unique constraints.

@Model
final class Grinder: NamedModel {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var name: String = ""
    /// No longer used: one grinder list serves both modes, and each mode remembers
    /// its own current grinder. Kept so older versions and iCloud records still match.
    var modeRaw: String = BrewMode.espresso.rawValue

    @Relationship(deleteRule: .nullify, inverse: \Recipe.grinder)
    var recipes: [Recipe]? = []

    init(uuid: UUID = UUID(), name: String, mode: BrewMode, createdAt: Date = Date()) {
        self.uuid = uuid
        self.name = name
        self.modeRaw = mode.rawValue
        self.createdAt = createdAt
    }
}

@Model
final class Tool: NamedModel {
    var uuid: UUID = UUID()
    var createdAt: Date = Date()
    var name: String = ""
    var modeRaw: String = BrewMode.espresso.rawValue

    @Relationship(deleteRule: .nullify, inverse: \Recipe.tool)
    var recipes: [Recipe]? = []

    init(uuid: UUID = UUID(), name: String, mode: BrewMode, createdAt: Date = Date()) {
        self.uuid = uuid
        self.name = name
        self.modeRaw = mode.rawValue
        self.createdAt = createdAt
    }
}
