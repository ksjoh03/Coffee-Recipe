//
//  CoffeeModel.swift
//  Coffee Recipe
//

import Foundation
import SwiftData
import CloudKit
import CoreData
import Observation

/// Which current item a selection refers to.
enum SelectionKind: String, CaseIterable {
    case grinder, tool, roastery
}

enum SyncStatus: Equatable {
    case checking, on, signedOut, storageFull, unavailable, off
}

/// The values the recipe form produces.
struct RecipeDraft: Equatable {
    var dose: Double
    var grindLow: String
    var grindHigh: String
    var yieldGrams: Double?
    var targetShotSeconds: Int?
    var waterTemperatureCelsius: Double?
    var notes: String
    var pours: [PourDraft]
}

struct PourDraft: Equatable {
    var position: Int
    var grams: Double
    var seconds: Int
}

/// How many of each item are saved.
struct DataCounts: Equatable {
    var grinders: Int
    var tools: Int
    var roasteries: Int
    var beans: Int
    var recipes: Int

    var isEmpty: Bool {
        grinders + tools + roasteries + beans + recipes == 0
    }

    /// For example "2 grinders, 1 tool, 3 roasteries, 12 beans, 1 recipe".
    var summary: String {
        func count(_ value: Int, _ singular: String, _ plural: String) -> String {
            "\(value) \(value == 1 ? singular : plural)"
        }
        return [
            count(grinders, "grinder", "grinders"),
            count(tools, "tool", "tools"),
            count(roasteries, "roastery", "roasteries"),
            count(beans, "bean", "beans"),
            count(recipes, "recipe", "recipes")
        ].joined(separator: ", ")
    }
}

/// Shared app state and every change to saved data.
///
/// Saved data lives in SwiftData. The current mode and each mode's current grinder,
/// tool, and roastery are saved per device in UserDefaults, so they never sync.
@MainActor
@Observable
final class CoffeeModel {

    static let cloudContainerID = "iCloud.com.johkeonsang.Coffee-Recipe"

    let context: ModelContext
    let cloudSyncEnabled: Bool
    private let defaults: UserDefaults

    /// Set when a change could not be saved; screens show it in an alert.
    var errorMessage: String?
    /// Goes up after an import or a duplicate merge deletes items, so screens that show
    /// data are rebuilt instead of reading items that no longer exist.
    private(set) var dataGeneration = 0
    private(set) var syncStatus: SyncStatus
    private var cloudStorageFull = false

    var currentMode: BrewMode {
        didSet { defaults.set(currentMode.rawValue, forKey: Keys.mode) }
    }

    private var selections: [String: String] {
        didSet { defaults.set(selections, forKey: Keys.selections) }
    }

    private enum Keys {
        static let mode = "currentMode"
        static let selections = "currentSelections"
    }

    init(context: ModelContext, cloudSyncEnabled: Bool, defaults: UserDefaults = .standard) {
        self.context = context
        self.cloudSyncEnabled = cloudSyncEnabled
        self.defaults = defaults
        self.currentMode = BrewMode(rawValue: defaults.string(forKey: Keys.mode) ?? "") ?? .espresso
        self.selections = defaults.dictionary(forKey: Keys.selections) as? [String: String] ?? [:]
        self.syncStatus = cloudSyncEnabled ? .checking : .off
    }

    // MARK: - Current selections

    private func selectionKey(_ kind: SelectionKind, _ mode: BrewMode) -> String {
        "\(mode.rawValue).\(kind.rawValue)"
    }

    func selectedID(_ kind: SelectionKind, mode: BrewMode? = nil) -> UUID? {
        selections[selectionKey(kind, mode ?? currentMode)].flatMap(UUID.init(uuidString:))
    }

    func select(_ kind: SelectionKind, _ id: UUID, mode: BrewMode? = nil) {
        selections[selectionKey(kind, mode ?? currentMode)] = id.uuidString
    }

    /// The current item, or the first one if the saved choice is gone (for example, deleted on another device).
    func current<T: NamedModel>(_ kind: SelectionKind, in items: [T]) -> T? {
        let items = items.filter(\.isAlive)
        if let id = selectedID(kind), let match = items.first(where: { $0.uuid == id }) {
            return match
        }
        return items.first
    }

    // MARK: - Saving

    /// Saves pending changes. On failure, undoes them and shows an error.
    @discardableResult
    func save() -> Bool {
        do {
            try context.save()
            return true
        } catch {
            context.rollback()
            errorMessage = "Your change couldn't be saved. \(error.localizedDescription)"
            return false
        }
    }

    private func fetchAll<T: PersistentModel>(_ type: T.Type) -> [T] {
        (try? context.fetch(FetchDescriptor<T>())) ?? []
    }

    // MARK: - Names

    static func cleanName(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func isNameTaken<T: NamedModel>(_ name: String, in items: [T], excluding: T? = nil) -> Bool {
        let cleaned = Self.cleanName(name)
        return items.contains { $0.uuid != excluding?.uuid && Self.cleanName($0.name) == cleaned }
    }

    func rename<T: NamedModel>(_ item: T, to name: String) -> Bool {
        item.name = Self.cleanName(name)
        return save()
    }

    func delete<T: PersistentModel>(_ item: T) -> Bool {
        context.delete(item)
        return save()
    }

    // MARK: - Grinders, tools, and roasteries

    /// Adds a grinder and makes it the current one.
    @discardableResult
    func addGrinder(named name: String) -> Bool {
        let grinder = Grinder(name: Self.cleanName(name), mode: currentMode)
        context.insert(grinder)
        guard save() else { return false }
        select(.grinder, grinder.uuid)
        return true
    }

    /// Adds a tool and makes it the current one.
    @discardableResult
    func addTool(named name: String) -> Bool {
        let tool = Tool(name: Self.cleanName(name), mode: currentMode)
        context.insert(tool)
        guard save() else { return false }
        select(.tool, tool.uuid)
        return true
    }

    /// The first-launch screen adds a grinder and a tool together.
    @discardableResult
    func addFirstEquipment(grinder grinderName: String, tool toolName: String) -> Bool {
        let grinder = Grinder(name: Self.cleanName(grinderName), mode: currentMode)
        let tool = Tool(name: Self.cleanName(toolName), mode: currentMode)
        context.insert(grinder)
        context.insert(tool)
        guard save() else { return false }
        select(.grinder, grinder.uuid)
        select(.tool, tool.uuid)
        return true
    }

    /// Adds a roastery and makes it the current one.
    @discardableResult
    func addRoastery(named name: String) -> Bool {
        let roastery = Roastery(name: Self.cleanName(name), mode: currentMode)
        context.insert(roastery)
        guard save() else { return false }
        select(.roastery, roastery.uuid)
        return true
    }

    // MARK: - Beans

    func addBean(name: String, colorName: String, roastDate: Date?, to roastery: Roastery) -> Bool {
        let bean = Bean(name: Self.cleanName(name), colorName: colorName, roastDate: roastDate)
        context.insert(bean)
        bean.roastery = roastery
        return save()
    }

    func updateBean(_ bean: Bean, name: String, colorName: String, roastDate: Date?) -> Bool {
        bean.name = Self.cleanName(name)
        bean.colorName = colorName
        bean.roastDate = roastDate
        return save()
    }

    // MARK: - Recipes

    /// Adds or updates the recipe for a bean, grinder, and tool. Returns the saved recipe.
    @discardableResult
    func saveRecipe(_ draft: RecipeDraft, editing existing: Recipe?, bean: Bean, grinder: Grinder, tool: Tool) -> Recipe? {
        #if DEBUG
        SpeedLog.start("Save a recipe edit")
        defer { SpeedLog.end("Save a recipe edit") }
        #endif

        let recipe: Recipe
        if let existing {
            recipe = existing
        } else if let match = bean.recipe(grinder: grinder, tool: tool) {
            recipe = match
        } else {
            recipe = Recipe()
            context.insert(recipe)
            recipe.bean = bean
            recipe.grinder = grinder
            recipe.tool = tool
        }

        recipe.dose = draft.dose
        recipe.grindLow = draft.grindLow
        recipe.grindHigh = draft.grindHigh
        recipe.yieldGrams = draft.yieldGrams
        recipe.targetShotSeconds = draft.targetShotSeconds
        recipe.waterTemperatureCelsius = draft.waterTemperatureCelsius
        recipe.notes = draft.notes
        recipe.updatedAt = Date()

        for old in Array(recipe.pours ?? []) {
            context.delete(old)
        }
        for pour in draft.pours {
            let step = PourStep(position: pour.position, grams: pour.grams, seconds: pour.seconds)
            context.insert(step)
            step.recipe = recipe
        }

        return save() ? recipe : nil
    }

    // MARK: - Sync

    /// Merges items that two devices created separately before syncing.
    func mergeDuplicates() {
        do {
            if try DuplicateMerger.merge(in: context) {
                dataGeneration += 1
            }
        } catch {
            context.rollback()
            print("Duplicate merge failed: \(error.localizedDescription)")
        }
    }

    func refreshSyncStatus() async {
        guard cloudSyncEnabled else {
            syncStatus = .off
            return
        }
        do {
            let status = try await CKContainer(identifier: Self.cloudContainerID).accountStatus()
            switch status {
            case .available:
                syncStatus = cloudStorageFull ? .storageFull : .on
            case .noAccount:
                syncStatus = .signedOut
            default:
                syncStatus = .unavailable
            }
        } catch {
            syncStatus = .unavailable
        }
    }

    /// Watches sync events for a full iCloud storage error.
    func handleCloudEvent(_ notification: Notification) {
        guard
            let event = notification.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey]
                as? NSPersistentCloudKitContainer.Event,
            event.endDate != nil
        else { return }

        if let error = event.error, Self.isQuotaError(error) {
            cloudStorageFull = true
        } else if event.succeeded && event.type == .export {
            cloudStorageFull = false
        }

        if cloudStorageFull, syncStatus == .on {
            syncStatus = .storageFull
        } else if !cloudStorageFull, syncStatus == .storageFull {
            syncStatus = .on
        }
    }

    private static func isQuotaError(_ error: Error) -> Bool {
        guard let ckError = error as? CKError else { return false }
        if ckError.code == .quotaExceeded { return true }
        return ckError.partialErrorsByItemID?.values.contains { ($0 as? CKError)?.code == .quotaExceeded } ?? false
    }

    // MARK: - Backup

    /// Writes a backup file to a temporary folder and returns its location for the share sheet.
    func makeBackupFile() -> URL? {
        #if DEBUG
        SpeedLog.start("Export a backup")
        defer { SpeedLog.end("Export a backup") }
        #endif
        do {
            let backup = try BackupService.makeBackup(from: context, settings: backupSettings())
            let data = try BackupService.encode(backup)

            let folder = FileManager.default.temporaryDirectory.appending(path: "Export", directoryHint: .isDirectory)
            try? FileManager.default.removeItem(at: folder)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let url = folder.appending(path: BackupService.suggestedFileName(for: backup.exportedAt))
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            errorMessage = "The backup couldn't be created. \(error.localizedDescription)"
            return nil
        }
    }

    /// Reads and checks a backup file without changing any data.
    func readBackup(at url: URL) throws -> BackupFile {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }

        let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        guard size <= BackupService.maximumFileSize else {
            throw BackupError.notABackup
        }
        let data = try Data(contentsOf: url)
        return try BackupService.decode(data)
    }

    /// Replaces all saved data with a checked backup. Nothing changes if saving fails.
    @discardableResult
    func restore(_ backup: BackupFile) -> Bool {
        #if DEBUG
        SpeedLog.start("Import a backup")
        defer { SpeedLog.end("Import a backup") }
        #endif
        BackupService.replaceAll(in: context, with: backup)
        guard save() else { return false }
        dataGeneration += 1

        if let mode = BrewMode(rawValue: backup.settings.currentMode) {
            currentMode = mode
        }
        var restored: [String: String] = [:]
        for selection in backup.settings.selections {
            if let mode = BrewMode(rawValue: selection.mode), let kind = SelectionKind(rawValue: selection.kind) {
                restored[selectionKey(kind, mode)] = selection.id.uuidString
            }
        }
        selections = restored
        mergeDuplicates()
        return true
    }

    // MARK: - Delete all data

    /// How much is saved, for the delete-all warning.
    func dataCounts() -> DataCounts {
        func count<T: PersistentModel>(_ type: T.Type) -> Int {
            (try? context.fetchCount(FetchDescriptor<T>())) ?? 0
        }
        return DataCounts(
            grinders: count(Grinder.self),
            tools: count(Tool.self),
            roasteries: count(Roastery.self),
            beans: count(Bean.self),
            recipes: count(Recipe.self)
        )
    }

    /// Deletes every grinder, tool, roastery, bean, and recipe so the app starts fresh.
    /// With iCloud sync on, the deletions reach the user's other devices too. Nothing changes if saving fails.
    @discardableResult
    func deleteAllData() -> Bool {
        BackupService.deleteEverything(in: context)
        guard save() else { return false }
        dataGeneration += 1
        selections = [:]
        return true
    }

    private func backupSettings() -> BackupFile.Settings {
        var list: [BackupFile.Selection] = []
        for mode in BrewMode.allCases {
            for kind in SelectionKind.allCases {
                if let id = selectedID(kind, mode: mode) {
                    list.append(.init(mode: mode.rawValue, kind: kind.rawValue, id: id))
                }
            }
        }
        return .init(currentMode: currentMode.rawValue, selections: list)
    }

    /// True when nothing has been saved yet.
    var isEmpty: Bool {
        fetchAll(Grinder.self).isEmpty && fetchAll(Tool.self).isEmpty && fetchAll(Roastery.self).isEmpty
    }
}
