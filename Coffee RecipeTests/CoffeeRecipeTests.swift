//
//  CoffeeRecipeTests.swift
//  Coffee RecipeTests
//
//  Tests for saving, backups, and merging duplicates from sync.
//

import Testing
import Foundation
import SwiftData
@testable import Coffee_Recipe

/// A fresh in-memory store for each test.
@MainActor
final class TestStore {
    let container: ModelContainer
    let model: CoffeeModel

    init() throws {
        let schema = Schema(CoffeeSchema.models)
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        container = try ModelContainer(for: schema, configurations: configuration)
        let defaults = UserDefaults(suiteName: "tests-\(UUID().uuidString)")!
        model = CoffeeModel(context: container.mainContext, cloudSyncEnabled: false, defaults: defaults)
    }

    var context: ModelContext { model.context }

    func count<T: PersistentModel>(_ type: T.Type) throws -> Int {
        try context.fetchCount(FetchDescriptor<T>())
    }

    func all<T: PersistentModel>(_ type: T.Type) throws -> [T] {
        try context.fetch(FetchDescriptor<T>())
    }

    /// One espresso and one drip setup, each with a roastery, a bean, and a recipe.
    @discardableResult
    func addSampleData() throws -> (bean: Bean, grinder: Grinder, tool: Tool) {
        model.currentMode = .drip
        #expect(model.addFirstEquipment(grinder: "C40", tool: "V60"))
        #expect(model.addRoastery(named: "Onyx"))
        let dripRoastery = try #require(try all(Roastery.self).first)
        #expect(model.addBean(name: "Geometry", colorName: "Grape", roastDate: Date(timeIntervalSince1970: 1_700_000_000), to: dripRoastery))
        let dripBean = try #require(dripRoastery.beans?.first)
        let dripGrinder = try #require(try all(Grinder.self).first)
        let dripTool = try #require(try all(Tool.self).first)
        let dripDraft = RecipeDraft(
            dose: 15, grindLow: "20", grindHigh: "22", yieldGrams: nil, targetShotSeconds: nil,
            waterTemperatureCelsius: 93, notes: "Swirl after bloom",
            pours: [
                PourDraft(position: 0, grams: 45, seconds: 30),
                PourDraft(position: 1, grams: 105, seconds: 30),
                PourDraft(position: 2, grams: 100, seconds: 45)
            ]
        )
        #expect(model.saveRecipe(dripDraft, editing: nil, bean: dripBean, grinder: dripGrinder, tool: dripTool) != nil)

        model.currentMode = .espresso
        #expect(model.addFirstEquipment(grinder: "DF64", tool: "Linea Mini"))
        #expect(model.addRoastery(named: "Stumptown"))
        let espressoRoastery = try #require(try all(Roastery.self).first { $0.modeRaw == "espresso" })
        #expect(model.addBean(name: "Hair Bender", colorName: "Dark Red", roastDate: nil, to: espressoRoastery))
        let bean = try #require(espressoRoastery.beans?.first)
        let grinder = try #require(try all(Grinder.self).first { $0.modeRaw == "espresso" })
        let tool = try #require(try all(Tool.self).first { $0.modeRaw == "espresso" })
        let draft = RecipeDraft(
            dose: 18, grindLow: "12", grindHigh: "14", yieldGrams: 36, targetShotSeconds: 28,
            waterTemperatureCelsius: nil, notes: "", pours: []
        )
        #expect(model.saveRecipe(draft, editing: nil, bean: bean, grinder: grinder, tool: tool) != nil)
        return (bean, grinder, tool)
    }
}

// MARK: - Numbers

@Suite struct NumberTextTests {

    @Test func parsesDecimalsInEitherFormat() {
        #expect(NumberText.double("18.5") == 18.5)
        #expect(NumberText.double("18,5") == 18.5)
        #expect(NumberText.double(" 20 ") == 20)
        #expect(NumberText.double("٣٠") == 30)
    }

    @Test func rejectsInvalidNumbers() {
        #expect(NumberText.double("") == nil)
        #expect(NumberText.double("abc") == nil)
        #expect(NumberText.double("-3") == nil)
        #expect(NumberText.double("inf") == nil)
    }

    @Test func timesMustBeWholeSeconds() {
        #expect(NumberText.wholeNumber("30") == 30)
        #expect(NumberText.wholeNumber("1.5") == nil)
        #expect(NumberText.wholeNumber("x") == nil)
    }

    @Test func formatsNumbersAndRatios() {
        #expect(NumberText.format(18) == "18")
        #expect(NumberText.format(18.5) == "18.5")
        #expect(NumberText.format(18.25) == "18.25")
        #expect(NumberText.ratio(16.04) == "1:16")
        #expect(NumberText.ratio(2.06) == "1:2.1")
    }
}

// MARK: - Models

@MainActor
@Suite struct ModelTests {

    @Test func roastAgeCountsCalendarDays() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let bean = Bean(name: "Test", colorName: "Grass", roastDate: now)
        #expect(bean.roastAgeText(now: now, calendar: calendar) == "Roasted today")
        bean.roastDate = calendar.date(byAdding: .day, value: -1, to: now)
        #expect(bean.roastAgeText(now: now, calendar: calendar) == "1 day since roast")
        bean.roastDate = calendar.date(byAdding: .day, value: -12, to: now)
        #expect(bean.roastAgeText(now: now, calendar: calendar) == "12 days since roast")
        bean.roastDate = nil
        #expect(bean.roastAgeText(now: now, calendar: calendar) == nil)
    }

    @Test func beanGridKeepsPhoneSizeAndAddsColumnsWhenWide() {
        // Phones: two columns, the same card size as before.
        let phoneWidths: [CGFloat] = [375, 393, 440]
        for width in phoneWidths {
            let grid = BeanGrid(width: width)
            #expect(grid.columns == 2)
            #expect(abs(grid.cardSize - (width - 90) / 2) < 0.001)
        }
        // Wide screens fit more cards, which stay near phone size.
        let wide = BeanGrid(width: 890)
        #expect(wide.columns == 4)
        #expect(wide.cardSize >= BeanGrid.minimumCardSize && wide.cardSize < 220)
        // Never fewer than two columns, even when very narrow.
        #expect(BeanGrid(width: 200).columns == 2)
    }

    @Test func ratioUsesYieldOrTotalWater() throws {
        let store = try TestStore()
        let recipe = Recipe()
        store.context.insert(recipe)
        recipe.dose = 18
        #expect(recipe.ratio(for: .espresso) == nil)
        recipe.yieldGrams = 36
        #expect(recipe.ratio(for: .espresso) == 2)

        recipe.dose = 15
        #expect(recipe.ratio(for: .drip) == nil)
        for (position, grams) in [(0, 45.0), (1, 195.0)] {
            let step = PourStep(position: position, grams: grams, seconds: 30)
            store.context.insert(step)
            step.recipe = recipe
        }
        #expect(recipe.ratio(for: .drip) == 16)
    }

    @Test func editingARecipeReplacesItsPours() throws {
        let store = try TestStore()
        let (bean, grinder, tool) = try store.addSampleData()
        let recipe = try #require(bean.recipe(grinder: grinder, tool: tool))

        let edit = RecipeDraft(
            dose: 19, grindLow: "11", grindHigh: "13", yieldGrams: 40, targetShotSeconds: 30,
            waterTemperatureCelsius: nil, notes: "Finer", pours: [PourDraft(position: 1, grams: 50, seconds: 10)]
        )
        #expect(store.model.saveRecipe(edit, editing: recipe, bean: bean, grinder: grinder, tool: tool) != nil)
        #expect(recipe.dose == 19)
        #expect(recipe.notes == "Finer")
        #expect(recipe.sortedPours.map(\.grams) == [50])
        #expect(try store.count(PourStep.self) == 4) // 3 drip steps + 1 new
    }

    @Test func onlyOneRecipePerBeanGrinderAndTool() throws {
        let store = try TestStore()
        let (bean, grinder, tool) = try store.addSampleData()
        let draft = RecipeDraft(
            dose: 20, grindLow: "1", grindHigh: "2", yieldGrams: 44, targetShotSeconds: nil,
            waterTemperatureCelsius: nil, notes: "", pours: []
        )
        // Adding again updates the existing recipe instead of creating a second one.
        #expect(store.model.saveRecipe(draft, editing: nil, bean: bean, grinder: grinder, tool: tool) != nil)
        #expect(bean.recipes?.count == 1)
        #expect(bean.recipe(grinder: grinder, tool: tool)?.dose == 20)
    }

    @Test func deletingARoasteryDeletesItsBeansRecipesAndPours() throws {
        let store = try TestStore()
        try store.addSampleData()
        let drip = try #require(try store.all(Roastery.self).first { $0.modeRaw == "drip" })
        #expect(store.model.delete(drip))
        #expect(try store.count(Roastery.self) == 1)
        #expect(try store.count(Bean.self) == 1)
        #expect(try store.count(Recipe.self) == 1)
        #expect(try store.count(PourStep.self) == 0)
        #expect(try store.count(Grinder.self) == 2)
    }

    @Test func missingSelectionFallsBackToFirstItem() throws {
        let store = try TestStore()
        store.model.currentMode = .espresso
        #expect(store.model.addGrinder(named: "B"))
        #expect(store.model.addGrinder(named: "A"))
        let grinders = try store.all(Grinder.self).sorted { $0.name < $1.name }
        #expect(store.model.current(.grinder, in: grinders)?.name == "A")

        store.model.select(.grinder, UUID())
        #expect(store.model.current(.grinder, in: grinders)?.name == "A")
        #expect(store.model.current(.grinder, in: [Grinder]()) == nil)
    }

    @Test func deleteAllDataLeavesNothingAndForgetsSelections() throws {
        let store = try TestStore()
        try store.addSampleData()
        #expect(store.model.dataCounts() == DataCounts(grinders: 2, tools: 2, roasteries: 2, beans: 2, recipes: 2))
        #expect(store.model.dataCounts().summary == "2 grinders, 2 tools, 2 roasteries, 2 beans, 2 recipes")
        #expect(store.model.selectedID(.grinder) != nil)

        #expect(store.model.deleteAllData())

        #expect(store.model.dataCounts().isEmpty)
        #expect(try store.count(PourStep.self) == 0)
        #expect(store.model.isEmpty)
        for mode in BrewMode.allCases {
            for kind in SelectionKind.allCases {
                #expect(store.model.selectedID(kind, mode: mode) == nil)
            }
        }

        // Starting fresh works like a first launch.
        #expect(store.model.addFirstEquipment(grinder: "C40", tool: "V60"))
        #expect(try store.count(Grinder.self) == 1)
    }

    @Test func deleteAllNeedsTheExactSentence() {
        #expect(DeleteAllDataView.matchesPhrase("I agree to delete all data"))
        #expect(DeleteAllDataView.matchesPhrase("  i agree to delete all data "))
        #expect(!DeleteAllDataView.matchesPhrase(""))
        #expect(!DeleteAllDataView.matchesPhrase("I agree"))
        #expect(!DeleteAllDataView.matchesPhrase("I agree to delete all data!"))
        #expect(!DeleteAllDataView.matchesPhrase("I agree to delete all"))
    }

    @Test func dataCountsUseSingularForOne() {
        let counts = DataCounts(grinders: 1, tools: 1, roasteries: 0, beans: 1, recipes: 3)
        #expect(counts.summary == "1 grinder, 1 tool, 0 roasteries, 1 bean, 3 recipes")
        #expect(!counts.isEmpty)
    }
}

// MARK: - Backups

/// Serialized because export reuses one temporary folder.
@MainActor
@Suite(.serialized) struct BackupTests {

    private func export(_ store: TestStore) throws -> BackupFile {
        let url = try #require(store.model.makeBackupFile())
        return try store.model.readBackup(at: url)
    }

    /// Screens can still hold items from before an import for a moment. Reading them must not crash.
    @Test func itemsFromBeforeAnImportAreSafeToRead() throws {
        let store = try TestStore()
        let (bean, grinder, tool) = try store.addSampleData()
        let roastery = try #require(bean.roastery)
        let backup = try export(store)

        #expect(store.model.restore(backup))

        #expect(roastery.sortedBeans.isEmpty)
        #expect(bean.recipe(grinder: grinder, tool: tool) == nil)
    }

    @Test func exportThenImportRestoresEverything() throws {
        let source = try TestStore()
        try source.addSampleData()
        let backup = try export(source)

        let target = try TestStore()
        #expect(target.model.restore(backup))

        #expect(try target.count(Grinder.self) == 2)
        #expect(try target.count(Tool.self) == 2)
        #expect(try target.count(Roastery.self) == 2)
        #expect(try target.count(Bean.self) == 2)
        #expect(try target.count(Recipe.self) == 2)
        #expect(try target.count(PourStep.self) == 3)
        #expect(target.model.currentMode == source.model.currentMode)
        #expect(target.model.selectedID(.grinder, mode: .drip) == source.model.selectedID(.grinder, mode: .drip))

        // Exporting the restored data gives the same content.
        var again = try export(target)
        again.exportedAt = backup.exportedAt
        #expect(again == backup)
    }

    @Test func importReplacesExistingData() throws {
        let source = try TestStore()
        source.model.currentMode = .espresso
        #expect(source.model.addFirstEquipment(grinder: "Niche", tool: "Flair"))
        let backup = try export(source)

        let target = try TestStore()
        try target.addSampleData()
        #expect(target.model.restore(backup))
        #expect(try target.all(Grinder.self).map(\.name) == ["Niche"])
        #expect(try target.count(Roastery.self) == 0)
        #expect(try target.count(Recipe.self) == 0)
        #expect(try target.count(PourStep.self) == 0)
    }

    @Test func rejectsFilesThatAreNotBackups() {
        #expect(throws: BackupError.notABackup) { try BackupService.decode(Data("hello".utf8)) }
        #expect(throws: BackupError.notABackup) { try BackupService.decode(Data(#"{"name": "something else"}"#.utf8)) }
    }

    @Test func rejectsNewerVersions() {
        let json = #"{"format": "coffee-recipe-backup", "version": 99}"#
        #expect(throws: BackupError.newerVersion) { try BackupService.decode(Data(json.utf8)) }
    }

    @Test func rejectsDamagedBackups() throws {
        let store = try TestStore()
        try store.addSampleData()
        var backup = try export(store)

        // A recipe pointing at a grinder that isn't in the file.
        backup.roasteries[0].beans[0].recipes[0].grinderID = UUID()
        let data = try BackupService.encode(backup)
        #expect(throws: BackupError.self) { try BackupService.decode(data) }

        // Truncated file.
        let good = try BackupService.encode(try export(store))
        #expect(throws: BackupError.self) { try BackupService.decode(good.prefix(good.count / 2)) }
    }

    @Test func failedImportLeavesDataUnchanged() throws {
        let store = try TestStore()
        try store.addSampleData()
        let url = FileManager.default.temporaryDirectory.appending(path: "damaged-\(UUID().uuidString).json")
        try Data(#"{"format": "coffee-recipe-backup", "version": 1, "grinders": 5}"#.utf8).write(to: url)

        #expect(throws: BackupError.self) { try store.model.readBackup(at: url) }
        #expect(try store.count(Recipe.self) == 2)
        #expect(try store.count(PourStep.self) == 3)
    }
}

// MARK: - Sync duplicates

@MainActor
@Suite struct DuplicateMergeTests {

    @Test func mergesSameNamedGrindersAndKeepsTheOldest() throws {
        let store = try TestStore()
        let older = Grinder(name: "DF64", mode: .espresso, createdAt: Date(timeIntervalSince1970: 100))
        let newer = Grinder(name: "DF64", mode: .espresso, createdAt: Date(timeIntervalSince1970: 200))
        let otherMode = Grinder(name: "DF64", mode: .drip, createdAt: Date(timeIntervalSince1970: 50))
        let tool = Tool(name: "Flair", mode: .espresso)
        let roastery = Roastery(name: "Onyx", mode: .espresso)
        let bean = Bean(name: "Geometry", colorName: "Grape")
        [older, newer, otherMode].forEach { store.context.insert($0) }
        store.context.insert(tool)
        store.context.insert(roastery)
        store.context.insert(bean)
        bean.roastery = roastery
        let recipe = Recipe()
        store.context.insert(recipe)
        recipe.bean = bean
        recipe.grinder = newer
        recipe.tool = tool
        try store.context.save()

        #expect(try DuplicateMerger.merge(in: store.context))
        let grinders = try store.all(Grinder.self)
        #expect(grinders.count == 2) // different modes are not duplicates
        #expect(recipe.grinder?.uuid == older.uuid)
        #expect(try store.count(Recipe.self) == 1)

        // Running again changes nothing.
        #expect(try DuplicateMerger.merge(in: store.context) == false)
    }

    @Test func mergesRoasteriesAndBeansWithoutLosingRecipes() throws {
        let store = try TestStore()
        let grinder = Grinder(name: "C40", mode: .drip)
        let tool = Tool(name: "V60", mode: .drip)
        let first = Roastery(name: "Onyx", mode: .drip, createdAt: Date(timeIntervalSince1970: 100))
        let second = Roastery(name: "Onyx", mode: .drip, createdAt: Date(timeIntervalSince1970: 200))
        [grinder].forEach { store.context.insert($0) }
        store.context.insert(tool)
        store.context.insert(first)
        store.context.insert(second)

        let beanA = Bean(name: "Geometry", colorName: "Grape", createdAt: Date(timeIntervalSince1970: 100))
        let beanB = Bean(name: "Geometry", colorName: "Lemon", roastDate: Date(timeIntervalSince1970: 5), createdAt: Date(timeIntervalSince1970: 200))
        let beanC = Bean(name: "Southern Weather", colorName: "Grass")
        [beanA, beanB, beanC].forEach { store.context.insert($0) }
        beanA.roastery = first
        beanB.roastery = second
        beanC.roastery = second

        let recipe = Recipe()
        store.context.insert(recipe)
        recipe.bean = beanB
        recipe.grinder = grinder
        recipe.tool = tool
        try store.context.save()

        #expect(try DuplicateMerger.merge(in: store.context))
        let roasteries = try store.all(Roastery.self)
        #expect(roasteries.count == 1)
        #expect(roasteries.first?.uuid == first.uuid)
        #expect(Set(roasteries.first?.beans?.map(\.name) ?? []) == ["Geometry", "Southern Weather"])
        #expect(try store.count(Bean.self) == 2)
        #expect(recipe.bean?.uuid == beanA.uuid)
        #expect(beanA.roastDate == Date(timeIntervalSince1970: 5))
        #expect(try store.count(Recipe.self) == 1)
    }

    @Test func keepsTheMostRecentlyEditedRecipe() throws {
        let store = try TestStore()
        let grinder = Grinder(name: "C40", mode: .drip)
        let tool = Tool(name: "V60", mode: .drip)
        let roastery = Roastery(name: "Onyx", mode: .drip)
        let bean = Bean(name: "Geometry", colorName: "Grape")
        store.context.insert(grinder)
        store.context.insert(tool)
        store.context.insert(roastery)
        store.context.insert(bean)
        bean.roastery = roastery

        let old = Recipe(updatedAt: Date(timeIntervalSince1970: 100))
        let new = Recipe(updatedAt: Date(timeIntervalSince1970: 200))
        for recipe in [old, new] {
            store.context.insert(recipe)
            recipe.bean = bean
            recipe.grinder = grinder
            recipe.tool = tool
        }
        new.dose = 16
        try store.context.save()

        #expect(try DuplicateMerger.merge(in: store.context))
        let recipes = try store.all(Recipe.self)
        #expect(recipes.count == 1)
        #expect(recipes.first?.dose == 16)
    }
}
