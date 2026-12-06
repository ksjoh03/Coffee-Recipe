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

/// Where a person is with Home's setup checklist. Saved per device.
enum GettingStarted: String {
    /// Not decided yet. Home decides the first time it appears.
    case undecided
    /// Home shows the checklist.
    case showing
    /// The first brew is done. Home says "You're all set" until it's closed or the app restarts.
    case allSet
    /// Closed, finished, or never needed.
    case done
}

/// The values the recipe form produces.
struct RecipeDraft: Equatable {
    var dose: Double
    var grind: String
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
    var machines: Int
    var drippers: Int
    var roasteries: Int
    var beans: Int
    var recipes: Int

    var isEmpty: Bool {
        grinders + machines + drippers + roasteries + beans + recipes == 0
    }

    /// For example "2 grinders, 1 machine, 2 drippers, 3 roasteries, 12 beans, 1 recipe".
    var summary: String {
        func count(_ value: Int, _ singular: String, _ plural: String) -> String {
            "\(value) \(value == 1 ? singular : plural)"
        }
        return [
            count(grinders, "grinder", "grinders"),
            count(machines, "machine", "machines"),
            count(drippers, "dripper", "drippers"),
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

    /// The setup checklist on Home. See `GettingStarted`.
    var gettingStarted: GettingStarted {
        didSet { defaults.set(gettingStarted.rawValue, forKey: Keys.gettingStarted) }
    }

    /// Whether a recipe has been saved on this device, so recipes arriving from
    /// iCloud can be told apart from the person working through the checklist.
    private var savedRecipeHere: Bool {
        didSet { defaults.set(savedRecipeHere, forKey: Keys.savedRecipeHere) }
    }

    private enum Keys {
        static let mode = "currentMode"
        static let selections = "currentSelections"
        static let gettingStarted = "gettingStarted"
        static let savedRecipeHere = "savedRecipeHere"
    }

    init(context: ModelContext, cloudSyncEnabled: Bool, defaults: UserDefaults = .standard) {
        self.context = context
        self.cloudSyncEnabled = cloudSyncEnabled
        self.defaults = defaults
        self.currentMode = BrewMode(rawValue: defaults.string(forKey: Keys.mode) ?? "") ?? .espresso
        self.selections = defaults.dictionary(forKey: Keys.selections) as? [String: String] ?? [:]
        self.syncStatus = cloudSyncEnabled ? .checking : .off
        // "You're all set" shows until it's closed or the app next starts.
        let checklist = GettingStarted(rawValue: defaults.string(forKey: Keys.gettingStarted) ?? "") ?? .undecided
        self.gettingStarted = checklist == .allSet ? .done : checklist
        self.savedRecipeHere = defaults.bool(forKey: Keys.savedRecipeHere)
    }

    // MARK: - Getting started

    /// Decides once whether Home shows the setup checklist. People who already have
    /// a recipe (from an earlier version, or from iCloud) don't need it, or the tips.
    func decideGettingStarted() {
        guard gettingStarted == .undecided else { return }
        let hasRecipe = ((try? context.fetchCount(FetchDescriptor<Recipe>())) ?? 0) > 0
        if hasRecipe {
            skipGettingStarted()
        } else {
            gettingStarted = .showing
        }
    }

    /// Called when a drip brew reaches its finish screen: the last step of the checklist.
    func finishedBrew() {
        if gettingStarted == .showing {
            gettingStarted = .allSet
        }
    }

    /// Hides the checklist for good.
    func closeGettingStarted() {
        gettingStarted = .done
    }

    /// Someone whose recipes came from a backup or another device already knows the
    /// app, so the checklist and the tips go away.
    private func skipGettingStarted() {
        gettingStarted = .done
        AppTips.dismissAll()
    }

    /// Called when changes arrive from iCloud. Recipes made on another device, before
    /// any were saved here, mean the person isn't new to the app.
    func checkSyncedRecipes() {
        guard gettingStarted == .showing, !savedRecipeHere else { return }
        if ((try? context.fetchCount(FetchDescriptor<Recipe>())) ?? 0) > 0 {
            skipGettingStarted()
        }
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

    /// The current item. Grinders are shared, so a mode with no grinder chosen yet uses the
    /// other mode's grinder. With no saved choice (the app was reinstalled, or the item was
    /// deleted on another device), it's the equipment of the most recently saved recipe in
    /// this mode, and only with no recipes the first item.
    func current<T: NamedModel>(_ kind: SelectionKind, in items: [T], mode: BrewMode? = nil) -> T? {
        let items = items.filter(\.isAlive)
        let mode = mode ?? currentMode
        var choices = [selectedID(kind, mode: mode)]
        if kind == .grinder {
            choices += BrewMode.allCases.filter { $0 != mode }.map { selectedID(kind, mode: $0) }
        }
        for case let id? in choices {
            if let match = items.first(where: { $0.uuid == id }) {
                return match
            }
        }
        return Self.lastUsed(items, mode: mode) ?? items.first
    }

    /// The grinder or tool of the most recently saved recipe in `mode`. The choice of
    /// equipment is kept on the device, but recipes sync, so after a reinstall this
    /// brings back what was in use instead of the first name in the list.
    static func lastUsed<T: NamedModel>(_ items: [T], mode: BrewMode) -> T? {
        func newestRecipe(_ item: T) -> Date? {
            let recipes: [Recipe]
            switch item {
            case let grinder as Grinder: recipes = grinder.recipes ?? []
            case let tool as Tool: recipes = tool.recipes ?? []
            default: return nil
            }
            return recipes
                .filter { $0.isAlive && $0.tool.map { $0.isAlive && $0.mode == mode } == true }
                .map(\.updatedAt)
                .max()
        }
        return items
            .compactMap { item in newestRecipe(item).map { (item, $0) } }
            .max { $0.1 < $1.1 }?
            .0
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

    nonisolated static func cleanName(_ name: String) -> String {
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

    // MARK: - Grinders and tools

    /// Adds a grinder, shared by both modes, and makes it the current one for `mode`.
    /// Pass `select: false` to add it without changing any mode's grinder, as Settings does.
    @discardableResult
    func addGrinder(named name: String, mode: BrewMode? = nil, select shouldSelect: Bool = true) -> Bool {
        let mode = mode ?? currentMode
        let grinder = Grinder(name: Self.cleanName(name), mode: mode)
        context.insert(grinder)
        guard save() else { return false }
        if shouldSelect {
            select(.grinder, grinder.uuid, mode: mode)
        }
        return true
    }

    /// Adds a tool and makes it the current one for its mode.
    @discardableResult
    func addTool(named name: String, mode: BrewMode? = nil) -> Bool {
        let mode = mode ?? currentMode
        let tool = Tool(name: Self.cleanName(name), mode: mode)
        context.insert(tool)
        guard save() else { return false }
        select(.tool, tool.uuid, mode: mode)
        return true
    }

    /// What a mode needs before its first recipe: a grinder and a machine or dripper.
    /// Leave a name blank to use one that already exists. For the grinder, that is
    /// the other mode's grinder, since both modes share one list.
    @discardableResult
    func addFirstEquipment(grinder grinderName: String, tool toolName: String, mode: BrewMode? = nil) -> Bool {
        let mode = mode ?? currentMode
        let grinder: Grinder
        if TextHelper.isBlank(grinderName) {
            let existing = (try? context.fetch(FetchDescriptor<Grinder>(sortBy: [SortDescriptor(\.name)]))) ?? []
            guard let shared = current(.grinder, in: existing, mode: mode) else { return false }
            grinder = shared
        } else {
            grinder = Grinder(name: Self.cleanName(grinderName), mode: mode)
            context.insert(grinder)
        }
        let tool: Tool
        if TextHelper.isBlank(toolName) {
            let raw = mode.rawValue
            let existing = (try? context.fetch(FetchDescriptor<Tool>(predicate: #Predicate { $0.modeRaw == raw }, sortBy: [SortDescriptor(\.name)]))) ?? []
            guard let match = current(.tool, in: existing, mode: mode) else {
                context.rollback()
                return false
            }
            tool = match
        } else {
            tool = Tool(name: Self.cleanName(toolName), mode: mode)
            context.insert(tool)
        }
        guard save() else { return false }
        select(.grinder, grinder.uuid, mode: mode)
        select(.tool, tool.uuid, mode: mode)
        return true
    }

    // MARK: - Roasteries

    /// Roastery names already used, for suggestions while typing.
    func roasteryNames() -> [String] {
        fetchAll(Roastery.self)
            .filter(\.isAlive)
            .map(\.name)
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    /// The roastery with this name, ignoring case and spaces at the ends. Nil when there is none.
    func roastery(named name: String) -> Roastery? {
        let cleaned = Self.cleanName(name)
        guard !cleaned.isEmpty else { return nil }
        return fetchAll(Roastery.self)
            .filter(\.isAlive)
            .sorted { $0.createdAt < $1.createdAt }
            .first { Self.cleanName($0.name).compare(cleaned, options: .caseInsensitive) == .orderedSame }
    }

    /// Finds the roastery by name or creates it. A blank name means no roastery.
    private func findOrCreateRoastery(named name: String) -> Roastery? {
        let cleaned = Self.cleanName(name)
        guard !cleaned.isEmpty else { return nil }
        if let existing = roastery(named: cleaned) {
            return existing
        }
        let roastery = Roastery(name: cleaned)
        context.insert(roastery)
        return roastery
    }

    /// Roasteries are only names on beans now, so one with no beans left is removed.
    /// Runs after a save, so the roastery's bean list is up to date.
    private func removeIfEmpty(_ roastery: Roastery?) {
        guard let roastery, roastery.isAlive else { return }
        guard (roastery.beans ?? []).allSatisfy({ !$0.isAlive }) else { return }
        context.delete(roastery)
        if !save() {
            // Not worth an error: an empty roastery is harmless and is tried again next time.
            errorMessage = nil
        }
    }

    // MARK: - Beans

    /// True when another bean has this name and the same roastery (or both have none).
    func isBeanNameTaken(_ name: String, roasteryName: String, excluding: Bean? = nil) -> Bool {
        let cleaned = Self.cleanName(name)
        let roasteryID = roastery(named: roasteryName)?.uuid
        let hasRoastery = !Self.cleanName(roasteryName).isEmpty
        return fetchAll(Bean.self).contains { bean in
            guard bean.isAlive, bean.uuid != excluding?.uuid, Self.cleanName(bean.name) == cleaned else { return false }
            if hasRoastery {
                // A roastery that doesn't exist yet can't hold a bean with this name.
                return roasteryID != nil && bean.roastery?.uuid == roasteryID
            }
            return bean.roastery == nil
        }
    }

    @discardableResult
    func addBean(name: String, colorName: String, roastDate: Date?, roasteryName: String = "") -> Bool {
        let bean = Bean(name: Self.cleanName(name), colorName: colorName, roastDate: roastDate)
        context.insert(bean)
        bean.roastery = findOrCreateRoastery(named: roasteryName)
        return save()
    }

    @discardableResult
    func updateBean(_ bean: Bean, name: String, colorName: String, roastDate: Date?, roasteryName: String) -> Bool {
        let oldRoastery = bean.roastery
        bean.name = Self.cleanName(name)
        bean.colorName = colorName
        bean.roastDate = roastDate
        bean.roastery = findOrCreateRoastery(named: roasteryName)
        guard save() else { return false }
        if oldRoastery?.uuid != bean.roastery?.uuid {
            removeIfEmpty(oldRoastery)
        }
        return true
    }

    /// Deletes a bean, its recipes, and its roastery if no other bean uses it.
    @discardableResult
    func deleteBean(_ bean: Bean) -> Bool {
        let roastery = bean.roastery
        context.delete(bean)
        guard save() else { return false }
        removeIfEmpty(roastery)
        return true
    }

    @discardableResult
    func setPinned(_ bean: Bean, _ pinned: Bool) -> Bool {
        bean.pinnedAt = pinned ? Date() : nil
        return save()
    }

    /// The mode a bean opens in: the only mode it has a recipe for, or else the last mode used.
    func startMode(for bean: Bean) -> BrewMode {
        let modes = BrewMode.allCases.filter { bean.hasRecipe(for: $0) }
        return modes.count == 1 ? modes[0] : currentMode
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
            savedRecipeHere = true
        }

        recipe.dose = draft.dose
        recipe.grindLow = draft.grind
        recipe.grindHigh = draft.grind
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

    /// True for iCloud's "storage full" error, on its own or inside a batch of errors.
    static func isQuotaError(_ error: Error) -> Bool {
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
        if backup.hasRecipes {
            skipGettingStarted()
        }
        return true
    }

    // MARK: - Delete all data

    /// How much is saved, for the delete-all warning.
    func dataCounts() -> DataCounts {
        func count<T: PersistentModel>(_ type: T.Type) -> Int {
            (try? context.fetchCount(FetchDescriptor<T>())) ?? 0
        }
        func tools(_ mode: BrewMode) -> Int {
            let raw = mode.rawValue
            return (try? context.fetchCount(FetchDescriptor<Tool>(predicate: #Predicate { $0.modeRaw == raw }))) ?? 0
        }
        return DataCounts(
            grinders: count(Grinder.self),
            machines: tools(.espresso),
            drippers: tools(.drip),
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
        dataCounts().isEmpty
    }
}
