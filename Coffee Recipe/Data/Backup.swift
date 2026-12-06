//
//  Backup.swift
//  Coffee Recipe
//

import Foundation
import SwiftData

/// The backup file. It is plain JSON so it can be checked before anything changes.
struct BackupFile: Codable, Equatable {
    static let formatName = "coffee-recipe-backup"
    /// Increase when the file layout changes, and keep reading older versions.
    /// Version 2 added beans without a roastery and pinned beans.
    static let currentVersion = 2

    var format: String = BackupFile.formatName
    var version: Int = BackupFile.currentVersion
    var exportedAt: Date
    var settings: Settings
    var grinders: [Equipment]
    var tools: [Equipment]
    var roasteries: [Roastery]
    /// Beans that don't name a roastery. Missing in version 1 files.
    var beansWithoutRoastery: [Bean]? = nil

    /// Whether any bean in the file has a recipe.
    var hasRecipes: Bool {
        let beans = roasteries.flatMap(\.beans) + (beansWithoutRoastery ?? [])
        return beans.contains { !$0.recipes.isEmpty }
    }

    struct Settings: Codable, Equatable {
        var currentMode: String
        var selections: [Selection]
    }

    struct Selection: Codable, Equatable {
        var mode: String
        var kind: String
        var id: UUID
    }

    struct Equipment: Codable, Equatable {
        var id: UUID
        var createdAt: Date
        var name: String
        var mode: String
    }

    struct Roastery: Codable, Equatable {
        var id: UUID
        var createdAt: Date
        var name: String
        var mode: String
        var beans: [Bean]
    }

    struct Bean: Codable, Equatable {
        var id: UUID
        var createdAt: Date
        var name: String
        var color: String
        var roastDate: Date?
        /// Missing in version 1 files.
        var pinnedAt: Date? = nil
        var recipes: [Recipe]
    }

    struct Recipe: Codable, Equatable {
        var id: UUID
        var createdAt: Date
        var updatedAt: Date
        var grinderID: UUID
        var toolID: UUID
        var dose: Double
        var grindLow: String
        var grindHigh: String
        var yieldGrams: Double?
        var targetShotSeconds: Int?
        var waterTemperatureCelsius: Double?
        var notes: String
        var pours: [Pour]
    }

    struct Pour: Codable, Equatable {
        var position: Int
        var grams: Double
        var seconds: Int
    }
}

enum BackupError: LocalizedError, Equatable {
    case notABackup
    case newerVersion
    case damaged(String)

    var errorDescription: String? {
        switch self {
        case .notABackup:
            return "This file isn't a Coffee Recipe backup."
        case .newerVersion:
            return "This backup was made by a newer version of Coffee Recipe. Update the app, then try again."
        case .damaged(let detail):
            return "This backup file is damaged and can't be imported. (\(detail))"
        }
    }
}

/// Bean card colors that exist in the asset catalog.
enum BeanColors {
    static let all = ["Dark Red", "Tangerine", "Lemon", "Grass", "Dark Mint", "Deep Blue", "Grape", "Hot Pink"]
}

@MainActor
enum BackupService {

    static let maximumFileSize = 50 * 1024 * 1024

    /// The question before an import replaces everything.
    static func confirmationMessage(for backup: BackupFile, cloudSyncEnabled: Bool) -> String {
        let place = cloudSyncEnabled
            ? "on this device and on your other devices signed in to iCloud"
            : "on this device"
        return "This backup has \(backup.summary). It will replace everything in Coffee Recipe \(place). This can't be undone."
    }

    // MARK: Export

    static func makeBackup(from context: ModelContext, settings: BackupFile.Settings, now: Date = Date()) throws -> BackupFile {
        // Fetch each type once and group in memory, so export doesn't load links one at a time.
        let grinders = try context.fetch(FetchDescriptor<Grinder>(sortBy: [SortDescriptor(\.name)]))
        let tools = try context.fetch(FetchDescriptor<Tool>(sortBy: [SortDescriptor(\.name)]))
        let roasteries = try context.fetch(FetchDescriptor<Roastery>(sortBy: [SortDescriptor(\.name)]))
        let beans = try context.fetch(FetchDescriptor<Bean>(sortBy: [SortDescriptor(\.name)]))
        let recipes = try context.fetch(FetchDescriptor<Recipe>(sortBy: [SortDescriptor(\.createdAt)]))
        let pours = try context.fetch(FetchDescriptor<PourStep>(sortBy: [SortDescriptor(\.position)]))

        // Grouped by the recipe itself: two copies of one recipe from sync share an id,
        // and grouping by id would give each copy the steps of both.
        let poursByRecipe = Dictionary(grouping: pours.filter(\.isAlive)) { $0.recipe?.persistentModelID }
        let recipesByBean = Dictionary(grouping: recipes) { $0.bean?.uuid }
        let beansByRoastery = Dictionary(grouping: beans) { $0.roastery?.uuid }

        func export(_ recipe: Recipe) -> BackupFile.Recipe? {
            // A recipe whose grinder or tool was deleted elsewhere is hidden, so it isn't exported.
            guard let grinderID = recipe.grinder?.uuid, let toolID = recipe.tool?.uuid else { return nil }
            return BackupFile.Recipe(
                id: recipe.uuid, createdAt: recipe.createdAt, updatedAt: recipe.updatedAt,
                grinderID: grinderID, toolID: toolID,
                dose: recipe.dose, grindLow: recipe.grindLow, grindHigh: recipe.grindHigh,
                yieldGrams: recipe.yieldGrams, targetShotSeconds: recipe.targetShotSeconds,
                waterTemperatureCelsius: recipe.waterTemperatureCelsius, notes: recipe.notes,
                pours: PourStep.onePerPosition(poursByRecipe[recipe.persistentModelID] ?? []).map {
                    BackupFile.Pour(position: $0.position, grams: $0.grams, seconds: $0.seconds)
                }
            )
        }

        func export(_ bean: Bean) -> BackupFile.Bean {
            BackupFile.Bean(
                id: bean.uuid, createdAt: bean.createdAt, name: bean.name,
                color: bean.colorName, roastDate: bean.roastDate, pinnedAt: bean.pinnedAt,
                recipes: (recipesByBean[bean.uuid] ?? []).compactMap(export)
            )
        }

        return BackupFile(
            exportedAt: now,
            settings: settings,
            grinders: grinders.map { .init(id: $0.uuid, createdAt: $0.createdAt, name: $0.name, mode: $0.modeRaw) },
            tools: tools.map { .init(id: $0.uuid, createdAt: $0.createdAt, name: $0.name, mode: $0.modeRaw) },
            roasteries: roasteries.map { roastery in
                BackupFile.Roastery(
                    id: roastery.uuid, createdAt: roastery.createdAt, name: roastery.name, mode: roastery.modeRaw,
                    beans: (beansByRoastery[roastery.uuid] ?? []).map(export)
                )
            },
            beansWithoutRoastery: (beansByRoastery[nil] ?? []).map(export)
        )
    }

    static func encode(_ backup: BackupFile) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(backup)
    }

    static func suggestedFileName(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return "Coffee Recipe Backup \(formatter.string(from: date)).json"
    }

    // MARK: Import

    /// Reads and checks a backup. Throws before anything is changed.
    nonisolated static func decode(_ data: Data) throws -> BackupFile {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        struct Header: Decodable {
            var format: String?
            var version: Int?
        }
        guard
            let header = try? decoder.decode(Header.self, from: data),
            header.format == BackupFile.formatName,
            let version = header.version,
            version >= 1
        else {
            throw BackupError.notABackup
        }
        guard version <= BackupFile.currentVersion else {
            throw BackupError.newerVersion
        }

        let backup: BackupFile
        do {
            backup = try decoder.decode(BackupFile.self, from: data)
        } catch {
            throw BackupError.damaged("unreadable data")
        }
        try validate(backup)
        return backup
    }

    nonisolated static func validate(_ backup: BackupFile) throws {
        func fail(_ detail: String) -> BackupError { .damaged(detail) }
        let modes = Set(BrewMode.allCases.map(\.rawValue))
        var ids = Set<UUID>()
        func claim(_ id: UUID) throws {
            guard ids.insert(id).inserted else { throw fail("an item appears twice") }
        }
        func checkName(_ name: String) throws {
            let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleaned.isEmpty, cleaned.count <= 100 else { throw fail("a name is empty or too long") }
        }
        func checkNumber(_ value: Double?, max: Double) throws {
            guard let value else { return }
            guard value.isFinite, value >= 0, value <= max else { throw fail("a number is out of range") }
        }

        guard modes.contains(backup.settings.currentMode) else { throw fail("unknown mode") }

        var grinderIDs = Set<UUID>()
        var toolModes: [UUID: String] = [:]
        for item in backup.grinders {
            try claim(item.id); try checkName(item.name)
            guard modes.contains(item.mode) else { throw fail("unknown mode") }
            grinderIDs.insert(item.id)
        }
        for item in backup.tools {
            try claim(item.id); try checkName(item.name)
            guard modes.contains(item.mode) else { throw fail("unknown mode") }
            toolModes[item.id] = item.mode
        }

        var beans: [BackupFile.Bean] = backup.beansWithoutRoastery ?? []
        for roastery in backup.roasteries {
            try claim(roastery.id); try checkName(roastery.name)
            guard modes.contains(roastery.mode) else { throw fail("unknown mode") }
            beans += roastery.beans
        }

        for bean in beans {
            try claim(bean.id); try checkName(bean.name)
            guard BeanColors.all.contains(bean.color) else { throw fail("unknown bean color") }
            for recipe in bean.recipes {
                try claim(recipe.id)
                // Grinders are shared by both modes, so a recipe's grinder can come from either.
                guard grinderIDs.contains(recipe.grinderID), toolModes[recipe.toolID] != nil
                else { throw fail("a recipe uses a missing grinder, machine or dripper") }
                try checkNumber(recipe.dose, max: 9_999)
                try checkNumber(recipe.yieldGrams, max: 9_999)
                try checkNumber(recipe.targetShotSeconds.map(Double.init), max: 9_999)
                try checkNumber(recipe.waterTemperatureCelsius, max: 110)
                guard recipe.grindLow.count <= 20, recipe.grindHigh.count <= 20, recipe.notes.count <= 5_000
                else { throw fail("a recipe field is too long") }
                // Older backups can list two steps at one position, from a recipe that held
                // duplicate steps after syncing. Import keeps the first instead of refusing the file.
                for pour in recipe.pours {
                    guard (0...100).contains(pour.position)
                    else { throw fail("pour steps are out of order") }
                    try checkNumber(pour.grams, max: 9_999)
                    try checkNumber(Double(pour.seconds), max: 9_999)
                }
            }
        }

        for selection in backup.settings.selections {
            guard modes.contains(selection.mode), SelectionKind(rawValue: selection.kind) != nil
            else { throw fail("unknown setting") }
        }
    }

    /// Deletes everything and rebuilds it from the backup. The caller saves, or rolls back on failure.
    static func replaceAll(in context: ModelContext, with backup: BackupFile) {
        deleteEverything(in: context)

        var grinders: [UUID: Grinder] = [:]
        for item in backup.grinders {
            let grinder = Grinder(uuid: item.id, name: item.name, mode: BrewMode(rawValue: item.mode) ?? .espresso, createdAt: item.createdAt)
            context.insert(grinder)
            grinders[item.id] = grinder
        }
        var tools: [UUID: Tool] = [:]
        for item in backup.tools {
            let tool = Tool(uuid: item.id, name: item.name, mode: BrewMode(rawValue: item.mode) ?? .espresso, createdAt: item.createdAt)
            context.insert(tool)
            tools[item.id] = tool
        }

        func insert(_ beanItem: BackupFile.Bean, in roastery: Roastery?) {
            let bean = Bean(uuid: beanItem.id, name: beanItem.name, colorName: beanItem.color, roastDate: beanItem.roastDate, createdAt: beanItem.createdAt)
            bean.pinnedAt = beanItem.pinnedAt
            context.insert(bean)
            bean.roastery = roastery
            for recipeItem in beanItem.recipes {
                let recipe = Recipe(uuid: recipeItem.id, createdAt: recipeItem.createdAt, updatedAt: recipeItem.updatedAt)
                context.insert(recipe)
                recipe.dose = recipeItem.dose
                recipe.grindLow = recipeItem.grindLow
                recipe.grindHigh = recipeItem.grindHigh
                recipe.yieldGrams = recipeItem.yieldGrams
                recipe.targetShotSeconds = recipeItem.targetShotSeconds
                recipe.waterTemperatureCelsius = recipeItem.waterTemperatureCelsius
                recipe.notes = recipeItem.notes
                recipe.bean = bean
                recipe.grinder = grinders[recipeItem.grinderID]
                recipe.tool = tools[recipeItem.toolID]
                var positions = Set<Int>()
                for pourItem in recipeItem.pours where positions.insert(pourItem.position).inserted {
                    let step = PourStep(position: pourItem.position, grams: pourItem.grams, seconds: pourItem.seconds)
                    context.insert(step)
                    step.recipe = recipe
                }
            }
        }

        for item in backup.roasteries {
            let roastery = Roastery(uuid: item.id, name: item.name, mode: BrewMode(rawValue: item.mode) ?? .espresso, createdAt: item.createdAt)
            context.insert(roastery)
            for beanItem in item.beans {
                insert(beanItem, in: roastery)
            }
        }
        for beanItem in backup.beansWithoutRoastery ?? [] {
            insert(beanItem, in: nil)
        }
    }

    /// Deletes every saved item. The caller saves, or rolls back on failure.
    static func deleteEverything(in context: ModelContext) {
        // Delete each object one by one (not a batch delete) so deletions sync through iCloud.
        deleteAll(PourStep.self, in: context)
        deleteAll(Recipe.self, in: context)
        deleteAll(Bean.self, in: context)
        deleteAll(Roastery.self, in: context)
        deleteAll(Grinder.self, in: context)
        deleteAll(Tool.self, in: context)
    }

    private static func deleteAll<T: PersistentModel>(_ type: T.Type, in context: ModelContext) {
        for item in (try? context.fetch(FetchDescriptor<T>())) ?? [] {
            context.delete(item)
        }
    }
}

extension BackupFile {
    /// A short summary for the import confirmation, such as "3 roasteries, 12 beans, 20 recipes".
    var summary: String {
        let allBeans = roasteries.flatMap(\.beans) + (beansWithoutRoastery ?? [])
        let beans = allBeans.count
        let recipes = allBeans.reduce(0) { $0 + $1.recipes.count }
        func count(_ value: Int, _ singular: String, _ plural: String) -> String {
            "\(value) \(value == 1 ? singular : plural)"
        }
        return [
            count(roasteries.count, "roastery", "roasteries"),
            count(beans, "bean", "beans"),
            count(recipes, "recipe", "recipes")
        ].joined(separator: ", ")
    }
}
