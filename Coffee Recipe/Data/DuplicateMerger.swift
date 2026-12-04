//
//  DuplicateMerger.swift
//  Coffee Recipe
//

import Foundation
import SwiftData

/// Two devices can each create the same item before they sync, such as a grinder named
/// "DF64" in espresso mode. This merges such duplicates.
///
/// Every device must pick the same survivor, or they would delete each other's copies.
/// So the oldest item wins, with its id as the tie-breaker; both values sync unchanged.
@MainActor
enum DuplicateMerger {

    /// Merges duplicates and saves. Returns true when anything changed.
    @discardableResult
    static func merge(in context: ModelContext) throws -> Bool {
        var extras: [any PersistentModel] = []

        for mode in BrewMode.allCases {
            let raw = mode.rawValue

            let grinders = try context.fetch(FetchDescriptor<Grinder>(predicate: #Predicate { $0.modeRaw == raw }))
            for group in duplicateGroups(grinders) {
                let keeper = group[0]
                for extra in group.dropFirst() {
                    for recipe in Array(extra.recipes ?? []) { recipe.grinder = keeper }
                    extras.append(extra)
                }
            }

            let tools = try context.fetch(FetchDescriptor<Tool>(predicate: #Predicate { $0.modeRaw == raw }))
            for group in duplicateGroups(tools) {
                let keeper = group[0]
                for extra in group.dropFirst() {
                    for recipe in Array(extra.recipes ?? []) { recipe.tool = keeper }
                    extras.append(extra)
                }
            }

            let roasteries = try context.fetch(FetchDescriptor<Roastery>(predicate: #Predicate { $0.modeRaw == raw }))
            for group in duplicateGroups(roasteries) {
                let keeper = group[0]
                for extra in group.dropFirst() {
                    for bean in Array(extra.beans ?? []) { bean.roastery = keeper }
                    extras.append(extra)
                }
            }
        }

        // Move links first and save, so deleting the extras can't cascade to what was moved.
        if !extras.isEmpty {
            try context.save()
        }

        // Beans with the same name in the same roastery.
        let beans = try context.fetch(FetchDescriptor<Bean>())
        let beanGroups = Dictionary(grouping: beans.filter { $0.roastery != nil }) {
            "\($0.roastery!.uuid)|\(clean($0.name))"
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

        let changed = !extras.isEmpty || removedRecipes
        if changed {
            try context.save()
        }
        return changed
    }

    private static func clean(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func duplicateGroups<T: NamedModel>(_ items: [T]) -> [[T]] {
        Dictionary(grouping: items) { clean($0.name) }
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
