//
//  DuplicateMerger.swift
//  Coffee Recipe
//

import Foundation
import SwiftData

/// Two devices can each create the same item before they sync, such as a grinder named
/// "DF64". This merges such duplicates. Grinders and roasteries match across modes,
/// machines and drippers (tools) match within a mode, and beans match within a roastery.
///
/// Every device must pick the same survivor, or they would delete each other's copies.
/// So the oldest item wins, with its id as the tie-breaker; both values sync unchanged.
@MainActor
enum DuplicateMerger {

    /// Merges duplicates and saves. Returns true when anything changed.
    @discardableResult
    static func merge(in context: ModelContext) throws -> Bool {
        var extras: [any PersistentModel] = []

        // One grinder list serves both modes, so grinders match by name across modes.
        // This also joins the separate espresso and drip grinders that older versions made.
        // Case still counts, as when naming a grinder.
        let grinders = try context.fetch(FetchDescriptor<Grinder>())
        for group in duplicateGroups(grinders) {
            let keeper = group[0]
            for extra in group.dropFirst() {
                for recipe in Array(extra.recipes ?? []) { recipe.grinder = keeper }
                extras.append(extra)
            }
        }

        for mode in BrewMode.allCases {
            let raw = mode.rawValue

            let tools = try context.fetch(FetchDescriptor<Tool>(predicate: #Predicate { $0.modeRaw == raw }))
            for group in duplicateGroups(tools) {
                let keeper = group[0]
                for extra in group.dropFirst() {
                    for recipe in Array(extra.recipes ?? []) { recipe.tool = keeper }
                    extras.append(extra)
                }
            }
        }

        // Beans are shared by both modes, so roasteries match by name across modes. This also
        // joins the separate espresso and drip roasteries that older versions made.
        let roasteries = try context.fetch(FetchDescriptor<Roastery>())
        // Case is ignored, as when a roastery name is typed on a bean.
        for group in duplicateGroups(roasteries, ignoringCase: true) {
            let keeper = group[0]
            for extra in group.dropFirst() {
                for bean in Array(extra.beans ?? []) { bean.roastery = keeper }
                extras.append(extra)
            }
        }

        // Move links first and save, so deleting the extras can't cascade to what was moved.
        if !extras.isEmpty {
            try context.save()
        }

        // Beans with the same name in the same roastery, or with no roastery.
        let beans = try context.fetch(FetchDescriptor<Bean>())
        let beanGroups = Dictionary(grouping: beans) {
            "\($0.roastery?.uuid.uuidString ?? "none")|\(clean($0.name))"
        }
        var movedRecipes = false
        for group in beanGroups.values where group.count > 1 {
            let sorted = group.sorted(by: isKeeper)
            let keeper = sorted[0]
            for extra in sorted.dropFirst() {
                for recipe in Array(extra.recipes ?? []) {
                    recipe.bean = keeper
                    movedRecipes = true
                }
                if keeper.roastDate == nil { keeper.roastDate = extra.roastDate }
                if keeper.pinnedAt == nil { keeper.pinnedAt = extra.pinnedAt }
                extras.append(extra)
            }
        }
        if movedRecipes {
            try context.save()
        }

        for extra in extras {
            context.delete(extra)
        }

        // Recipes for the same bean, grinder, and tool: the most recently edited wins.
        let recipes = try context.fetch(FetchDescriptor<Recipe>())
        let recipeGroups = Dictionary(grouping: recipes.filter { recipe in
            recipe.bean != nil && recipe.grinder != nil && recipe.tool != nil && !recipe.isDeleted
        }) { recipe in
            "\(recipe.bean!.uuid)|\(recipe.grinder!.uuid)|\(recipe.tool!.uuid)"
        }
        var removedRecipes = false
        for group in recipeGroups.values where group.count > 1 {
            let sorted = group.sorted { a, b in
                a.updatedAt != b.updatedAt ? a.updatedAt > b.updatedAt : a.uuid.uuidString < b.uuid.uuidString
            }
            for extra in sorted.dropFirst() {
                context.delete(extra)
                removedRecipes = true
            }
        }

        // Steps at the same position in one drip recipe. Steps of recipes deleted above go with them.
        let steps = try context.fetch(FetchDescriptor<PourStep>()).filter { step in
            step.isAlive && step.recipe?.isAlive == true
        }
        var removedSteps = false
        for group in Dictionary(grouping: steps, by: { $0.recipe!.persistentModelID }).values {
            let keep = Set(PourStep.onePerPosition(group).map(\.persistentModelID))
            for step in group where !keep.contains(step.persistentModelID) {
                context.delete(step)
                removedSteps = true
            }
        }

        let changed = !extras.isEmpty || removedRecipes || removedSteps
        if changed {
            try context.save()
        }
        return changed
    }

    private static func clean(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func duplicateGroups<T: NamedModel>(_ items: [T], ignoringCase: Bool = false) -> [[T]] {
        Dictionary(grouping: items) { ignoringCase ? clean($0.name).lowercased() : clean($0.name) }
            .values
            .filter { $0.count > 1 }
            .map { $0.sorted(by: isKeeper) }
    }

    private static func isKeeper<T: NamedModel>(_ a: T, _ b: T) -> Bool {
        a.createdAt != b.createdAt ? a.createdAt < b.createdAt : a.uuid.uuidString < b.uuid.uuidString
    }

    private static func isKeeper(_ a: Bean, _ b: Bean) -> Bool {
        a.createdAt != b.createdAt ? a.createdAt < b.createdAt : a.uuid.uuidString < b.uuid.uuidString
    }
}
