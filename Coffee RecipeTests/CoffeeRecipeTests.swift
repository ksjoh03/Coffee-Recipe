//
//  CoffeeRecipeTests.swift
//  Coffee RecipeTests
//
//  Tests for saving, backups, and merging duplicates from sync.
//

import Testing
import Foundation
import SwiftData
import CloudKit
@testable import Coffee_Recipe

/// A fresh in-memory store for each test.
@MainActor
final class TestStore {
    let container: ModelContainer
    let model: CoffeeModel
    /// This store's own settings, so tests never share or touch the app's.
    let defaults: UserDefaults

    init() throws {
        let schema = Schema(CoffeeSchema.models)
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        container = try ModelContainer(for: schema, configurations: configuration)
        defaults = UserDefaults(suiteName: "tests-\(UUID().uuidString)")!
        model = CoffeeModel(context: container.mainContext, cloudSyncEnabled: false, defaults: defaults)
    }

    /// A new model on the same data and settings, as after the app restarts.
    func reopen() -> CoffeeModel {
        CoffeeModel(context: container.mainContext, cloudSyncEnabled: false, defaults: defaults)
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
        #expect(model.addBean(name: "Geometry", colorName: "Grape", roastDate: Date(timeIntervalSince1970: 1_700_000_000), roasteryName: "Onyx"))
        let dripBean = try #require(try all(Bean.self).first { $0.name == "Geometry" })
        let dripGrinder = try #require(try all(Grinder.self).first)
        let dripTool = try #require(try all(Tool.self).first)
        let dripDraft = RecipeDraft(
            dose: 15, grind: "20", yieldGrams: nil, targetShotSeconds: nil,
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
        #expect(model.addBean(name: "Hair Bender", colorName: "Dark Red", roastDate: nil, roasteryName: "Stumptown"))
        let bean = try #require(try all(Bean.self).first { $0.name == "Hair Bender" })
        let grinder = try #require(try all(Grinder.self).first { $0.modeRaw == "espresso" })
        let tool = try #require(try all(Tool.self).first { $0.modeRaw == "espresso" })
        let draft = RecipeDraft(
            dose: 18, grind: "12", yieldGrams: 36, targetShotSeconds: 28,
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
        // Phones: two columns filling the width between the 20pt margins and 16pt gap.
        let phoneWidths: [CGFloat] = [375, 393, 440]
        for width in phoneWidths {
            let grid = BeanGrid(width: width)
            #expect(grid.columns == 2)
            #expect(abs(grid.cardSize - (width - 40 - 16) / 2) < 0.001)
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
            dose: 19, grind: "11", yieldGrams: 40, targetShotSeconds: 30,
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
            dose: 20, grind: "1", yieldGrams: 44, targetShotSeconds: nil,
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
        let onyx = try #require(store.model.roastery(named: "Onyx"))
        #expect(store.model.delete(onyx))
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

    @Test func afterAReinstallTheMostRecentRecipesEquipmentIsCurrent() throws {
        // Recipes sync but the choice of equipment stays on the device, so a reinstalled
        // phone has recipes and no choice. It used to fall back to the first name.
        let store = try TestStore()
        let context = store.context
        let comandante = Grinder(name: "Comandante", mode: .drip)
        let ode = Grinder(name: "Ode", mode: .drip)
        let april = Tool(name: "April", mode: .drip)
        let v60 = Tool(name: "V60", mode: .drip)
        let flair = Tool(name: "Flair", mode: .espresso)
        [comandante, ode].forEach { context.insert($0) }
        [april, v60, flair].forEach { context.insert($0) }
        func addRecipe(_ grinder: Grinder, _ tool: Tool, daysAgo: Double) -> Recipe {
            let recipe = Recipe(updatedAt: Date(timeIntervalSinceNow: -daysAgo * 86_400))
            context.insert(recipe)
            recipe.grinder = grinder
            recipe.tool = tool
            return recipe
        }
        _ = addRecipe(comandante, april, daysAgo: 30)
        let newestDrip = addRecipe(ode, v60, daysAgo: 2)
        // The newest recipe of all is espresso, which doesn't count for drip.
        _ = addRecipe(comandante, flair, daysAgo: 1)
        try context.save()

        let model = store.model
        let grinders = try store.all(Grinder.self).sorted { $0.name < $1.name }
        let drippers = try store.all(Tool.self).filter { $0.mode == .drip }.sorted { $0.name < $1.name }
        #expect(model.current(.grinder, in: grinders, mode: .drip)?.name == "Ode")
        #expect(model.current(.tool, in: drippers, mode: .drip)?.name == "V60")
        #expect(model.current(.grinder, in: grinders, mode: .espresso)?.name == "Comandante")

        // A deleted recipe doesn't count.
        context.delete(newestDrip)
        try context.save()
        #expect(model.current(.grinder, in: grinders, mode: .drip)?.name == "Comandante")
        #expect(model.current(.tool, in: drippers, mode: .drip)?.name == "April")

        // A choice made on this device still wins.
        model.select(.tool, v60.uuid, mode: .drip)
        #expect(model.current(.tool, in: drippers, mode: .drip)?.name == "V60")
    }

    @Test func deleteAllDataLeavesNothingAndForgetsSelections() throws {
        let store = try TestStore()
        try store.addSampleData()
        #expect(store.model.dataCounts() == DataCounts(grinders: 2, machines: 1, drippers: 1, roasteries: 2, beans: 2, recipes: 2))
        #expect(store.model.dataCounts().summary == "2 grinders, 1 machine, 1 dripper, 2 roasteries, 2 beans, 2 recipes")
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

    @Test func roasteriesAreMatchedByNameAndRemovedWhenEmpty() throws {
        let store = try TestStore()
        let model = store.model
        #expect(model.addBean(name: "Geometry", colorName: "Grape", roastDate: nil, roasteryName: "Onyx"))
        #expect(model.addBean(name: "Monarch", colorName: "Lemon", roastDate: nil, roasteryName: "  onyx "))
        #expect(model.addBean(name: "Kenya", colorName: "Grass", roastDate: nil))
        #expect(try store.count(Roastery.self) == 1)
        #expect(model.roasteryNames() == ["Onyx"])

        let geometry = try #require(try store.all(Bean.self).first { $0.name == "Geometry" })
        let monarch = try #require(try store.all(Bean.self).first { $0.name == "Monarch" })
        let kenya = try #require(try store.all(Bean.self).first { $0.name == "Kenya" })
        #expect(monarch.roasteryName == "Onyx")
        #expect(kenya.roasteryName == nil)

        // Moving one bean away keeps the roastery for the other.
        #expect(model.updateBean(monarch, name: "Monarch", colorName: "Lemon", roastDate: nil, roasteryName: "Stumptown"))
        #expect(Set(model.roasteryNames()) == ["Onyx", "Stumptown"])

        // The last bean leaving a roastery removes it.
        #expect(model.updateBean(geometry, name: "Geometry", colorName: "Grape", roastDate: nil, roasteryName: ""))
        #expect(model.roasteryNames() == ["Stumptown"])
        #expect(geometry.roasteryName == nil)

        #expect(model.deleteBean(monarch))
        #expect(try store.count(Roastery.self) == 0)
        #expect(try store.count(Bean.self) == 2)
    }

    @Test func beanNamesAreUniquePerRoastery() throws {
        let store = try TestStore()
        let model = store.model
        #expect(model.addBean(name: "Geometry", colorName: "Grape", roastDate: nil, roasteryName: "Onyx"))
        #expect(model.addBean(name: "Kenya", colorName: "Grass", roastDate: nil))
        #expect(model.isBeanNameTaken("Geometry", roasteryName: "onyx"))
        #expect(!model.isBeanNameTaken("Geometry", roasteryName: "Stumptown"))
        #expect(!model.isBeanNameTaken("Geometry", roasteryName: ""))
        #expect(model.isBeanNameTaken(" Kenya ", roasteryName: ""))
        #expect(!model.isBeanNameTaken("Kenya", roasteryName: "Onyx"))
        let geometry = try #require(try store.all(Bean.self).first { $0.name == "Geometry" })
        #expect(!model.isBeanNameTaken("Geometry", roasteryName: "Onyx", excluding: geometry))
    }

    @Test func homeShowsPinnedFirstThenNewest() throws {
        let store = try TestStore()
        let model = store.model
        for (index, name) in ["Oldest", "Middle", "Newest"].enumerated() {
            let bean = Bean(name: name, colorName: "Grape", createdAt: Date(timeIntervalSince1970: Double(index) * 100))
            store.context.insert(bean)
        }
        try store.context.save()
        func order() throws -> [String] { try store.all(Bean.self).sorted(by: Bean.homeOrder).map(\.name) }
        #expect(try order() == ["Newest", "Middle", "Oldest"])

        let oldest = try #require(try store.all(Bean.self).first { $0.name == "Oldest" })
        let middle = try #require(try store.all(Bean.self).first { $0.name == "Middle" })
        #expect(model.setPinned(oldest, true))
        #expect(try order() == ["Oldest", "Newest", "Middle"])

        // The most recently pinned is on top.
        middle.pinnedAt = (oldest.pinnedAt ?? Date()).addingTimeInterval(10)
        #expect(try order() == ["Middle", "Oldest", "Newest"])

        #expect(model.setPinned(middle, false))
        #expect(model.setPinned(oldest, false))
        #expect(try order() == ["Newest", "Middle", "Oldest"])
    }

    @Test func searchMatchesBeanOrRoastery() throws {
        let store = try TestStore()
        #expect(store.model.addBean(name: "Hair Bender", colorName: "Dark Red", roastDate: nil, roasteryName: "Stumptown"))
        #expect(store.model.addBean(name: "Café Kenya", colorName: "Grass", roastDate: nil))
        let hairBender = try #require(try store.all(Bean.self).first { $0.name == "Hair Bender" })
        let kenya = try #require(try store.all(Bean.self).first { $0.name == "Café Kenya" })
        #expect(hairBender.matches(search: "bender"))
        #expect(hairBender.matches(search: "STUMP"))
        #expect(hairBender.matches(search: "  "))
        #expect(!hairBender.matches(search: "onyx"))
        #expect(kenya.matches(search: "cafe"))
        #expect(!kenya.matches(search: "stumptown"))
    }

    @Test func aBeanHoldsRecipesForBothModes() throws {
        let store = try TestStore()
        let model = store.model
        #expect(model.addFirstEquipment(grinder: "DF64", tool: "Linea Mini", mode: .espresso))
        #expect(model.addFirstEquipment(grinder: "C40", tool: "V60", mode: .drip))
        #expect(model.addBean(name: "Geometry", colorName: "Grape", roastDate: nil, roasteryName: "Onyx"))
        let bean = try #require(try store.all(Bean.self).first)
        let espressoGrinder = try #require(try store.all(Grinder.self).first { $0.mode == .espresso })
        let espressoTool = try #require(try store.all(Tool.self).first { $0.mode == .espresso })
        let dripGrinder = try #require(try store.all(Grinder.self).first { $0.mode == .drip })
        let dripTool = try #require(try store.all(Tool.self).first { $0.mode == .drip })

        // With no recipes, a bean opens in the last mode used.
        model.currentMode = .drip
        #expect(model.startMode(for: bean) == .drip)

        let espresso = RecipeDraft(dose: 18, grind: "12", yieldGrams: 36, targetShotSeconds: 28, waterTemperatureCelsius: nil, notes: "", pours: [])
        #expect(model.saveRecipe(espresso, editing: nil, bean: bean, grinder: espressoGrinder, tool: espressoTool) != nil)
        #expect(bean.hasRecipe(for: .espresso))
        #expect(!bean.hasRecipe(for: .drip))
        // With a recipe for only one mode, it opens there.
        #expect(model.startMode(for: bean) == .espresso)

        let drip = RecipeDraft(dose: 15, grind: "20", yieldGrams: nil, targetShotSeconds: nil, waterTemperatureCelsius: 93, notes: "", pours: [PourDraft(position: 0, grams: 45, seconds: 30)])
        #expect(model.saveRecipe(drip, editing: nil, bean: bean, grinder: dripGrinder, tool: dripTool) != nil)
        #expect(bean.recipe(grinder: espressoGrinder, tool: espressoTool)?.dose == 18)
        #expect(bean.recipe(grinder: dripGrinder, tool: dripTool)?.dose == 15)
        #expect(model.startMode(for: bean) == .drip)

        // Each mode keeps its own current grinder.
        #expect(model.current(.grinder, in: try store.all(Grinder.self), mode: .espresso)?.uuid == espressoGrinder.uuid)
        #expect(model.current(.grinder, in: try store.all(Grinder.self), mode: .drip)?.uuid == dripGrinder.uuid)
    }

    @Test func dataCountsUseSingularForOne() {
        let counts = DataCounts(grinders: 1, machines: 2, drippers: 1, roasteries: 0, beans: 1, recipes: 3)
        #expect(counts.summary == "1 grinder, 2 machines, 1 dripper, 0 roasteries, 1 bean, 3 recipes")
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

    @Test func beansWithoutRoasteryAndPinsSurviveABackup() throws {
        let source = try TestStore()
        try source.addSampleData()
        #expect(source.model.addBean(name: "Kenya", colorName: "Grass", roastDate: nil))
        let kenya = try #require(try source.all(Bean.self).first { $0.name == "Kenya" })
        #expect(source.model.setPinned(kenya, true))
        let backup = try export(source)
        #expect(backup.version == 2)
        #expect(backup.beansWithoutRoastery?.map(\.name) == ["Kenya"])
        #expect(backup.summary == "2 roasteries, 3 beans, 2 recipes")

        let target = try TestStore()
        #expect(target.model.restore(backup))
        let restored = try #require(try target.all(Bean.self).first { $0.name == "Kenya" })
        #expect(restored.roastery == nil)
        // Backups store times to the second.
        let pinned = try #require(kenya.pinnedAt)
        #expect(abs((restored.pinnedAt ?? .distantPast).timeIntervalSince(pinned)) < 1)
        #expect(try target.count(Bean.self) == 3)
    }

    @Test func importsVersionOneBackups() throws {
        // A file from the first release: no pins, every bean in a roastery,
        // and separate espresso and drip roasteries with the same name.
        let json = #"""
        {
          "format": "coffee-recipe-backup", "version": 1, "exportedAt": "2026-11-01T10:00:00Z",
          "settings": {"currentMode": "drip", "selections": []},
          "grinders": [
            {"id": "00000000-0000-0000-0000-000000000001", "createdAt": "2026-01-01T00:00:00Z", "name": "DF64", "mode": "espresso"},
            {"id": "00000000-0000-0000-0000-000000000002", "createdAt": "2026-01-01T00:00:00Z", "name": "C40", "mode": "drip"}
          ],
          "tools": [
            {"id": "00000000-0000-0000-0000-000000000003", "createdAt": "2026-01-01T00:00:00Z", "name": "Flair", "mode": "espresso"},
            {"id": "00000000-0000-0000-0000-000000000004", "createdAt": "2026-01-01T00:00:00Z", "name": "V60", "mode": "drip"}
          ],
          "roasteries": [
            {"id": "00000000-0000-0000-0000-000000000005", "createdAt": "2026-01-01T00:00:00Z", "name": "Onyx", "mode": "espresso",
             "beans": [{"id": "00000000-0000-0000-0000-000000000007", "createdAt": "2026-01-02T00:00:00Z", "name": "Geometry", "color": "Grape",
               "recipes": [{"id": "00000000-0000-0000-0000-000000000009", "createdAt": "2026-01-03T00:00:00Z", "updatedAt": "2026-01-03T00:00:00Z",
                 "grinderID": "00000000-0000-0000-0000-000000000001", "toolID": "00000000-0000-0000-0000-000000000003",
                 "dose": 18, "grindLow": "12", "grindHigh": "14", "yieldGrams": 36, "notes": "", "pours": []}]}]},
            {"id": "00000000-0000-0000-0000-000000000006", "createdAt": "2026-01-05T00:00:00Z", "name": "Onyx", "mode": "drip",
             "beans": [{"id": "00000000-0000-0000-0000-000000000008", "createdAt": "2026-01-06T00:00:00Z", "name": "Geometry", "color": "Lemon",
               "recipes": [{"id": "00000000-0000-0000-0000-00000000000A", "createdAt": "2026-01-07T00:00:00Z", "updatedAt": "2026-01-07T00:00:00Z",
                 "grinderID": "00000000-0000-0000-0000-000000000002", "toolID": "00000000-0000-0000-0000-000000000004",
                 "dose": 15, "grindLow": "20", "grindHigh": "22", "waterTemperatureCelsius": 93, "notes": "",
                 "pours": [{"position": 0, "grams": 45, "seconds": 30}]}]}]}
          ]
        }
        """#
        let backup = try BackupService.decode(Data(json.utf8))
        let store = try TestStore()
        #expect(store.model.restore(backup))

        // The two Onyx roasteries and their Geometry beans become one, with both recipes.
        #expect(try store.count(Roastery.self) == 1)
        let beans = try store.all(Bean.self)
        #expect(beans.count == 1)
        let bean = try #require(beans.first)
        #expect(bean.hasRecipe(for: .espresso))
        #expect(bean.hasRecipe(for: .drip))
        #expect(bean.pinnedAt == nil)
        #expect(try store.count(Recipe.self) == 2)
    }

    @Test func duplicateStepsAreExportedOnceAndOlderBackupsWithThemStillImport() throws {
        let source = try TestStore()
        try source.addSampleData()
        let recipe = try #require(try source.all(Recipe.self).first { $0.tool?.name == "V60" })
        let extraBloom = PourStep(position: 0, grams: 45, seconds: 30)
        source.context.insert(extraBloom)
        extraBloom.recipe = recipe
        try source.context.save()

        var backup = try export(source)
        let pours = { (backup: BackupFile) in
            backup.roasteries.flatMap(\.beans).flatMap(\.recipes).flatMap(\.pours)
        }
        #expect(pours(backup).map(\.position) == [0, 1, 2])

        // A backup from before the fix lists the bloom twice.
        backup.roasteries[backup.roasteries.firstIndex { $0.name == "Onyx" }!].beans[0].recipes[0].pours
            .insert(.init(position: 0, grams: 45, seconds: 30), at: 0)
        #expect(pours(backup).count == 4)
        let decoded = try BackupService.decode(try BackupService.encode(backup))

        let target = try TestStore()
        #expect(target.model.restore(decoded))
        #expect(try target.count(PourStep.self) == 3)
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

    @Test func mergesSameNamedGrindersAcrossModesAndKeepsTheOldest() throws {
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
        // Grinders are shared by both modes, so the drip DF64 is a duplicate too.
        #expect(grinders.count == 1)
        #expect(recipe.grinder?.uuid == otherMode.uuid)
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

    @Test func joinsEspressoAndDripRoasteriesFromOlderVersions() throws {
        let store = try TestStore()
        let espressoGrinder = Grinder(name: "DF64", mode: .espresso)
        let espressoTool = Tool(name: "Flair", mode: .espresso)
        let dripGrinder = Grinder(name: "C40", mode: .drip)
        let dripTool = Tool(name: "V60", mode: .drip)
        [espressoGrinder, dripGrinder].forEach { store.context.insert($0) }
        [espressoTool, dripTool].forEach { store.context.insert($0) }
        let espressoOnyx = Roastery(name: "Onyx", mode: .espresso, createdAt: Date(timeIntervalSince1970: 100))
        let dripOnyx = Roastery(name: "onyx", mode: .drip, createdAt: Date(timeIntervalSince1970: 200))
        store.context.insert(espressoOnyx)
        store.context.insert(dripOnyx)
        let espressoBean = Bean(name: "Geometry", colorName: "Grape", createdAt: Date(timeIntervalSince1970: 100))
        let dripBean = Bean(name: "Geometry", colorName: "Lemon", createdAt: Date(timeIntervalSince1970: 200))
        dripBean.pinnedAt = Date(timeIntervalSince1970: 300)
        store.context.insert(espressoBean)
        store.context.insert(dripBean)
        espressoBean.roastery = espressoOnyx
        dripBean.roastery = dripOnyx
        for (bean, grinder, tool) in [(espressoBean, espressoGrinder, espressoTool), (dripBean, dripGrinder, dripTool)] {
            let recipe = Recipe()
            store.context.insert(recipe)
            recipe.bean = bean
            recipe.grinder = grinder
            recipe.tool = tool
        }
        try store.context.save()

        #expect(try DuplicateMerger.merge(in: store.context))
        #expect(try store.all(Roastery.self).map(\.uuid) == [espressoOnyx.uuid])
        let beans = try store.all(Bean.self)
        #expect(beans.map(\.uuid) == [espressoBean.uuid])
        #expect(espressoBean.hasRecipe(for: .espresso))
        #expect(espressoBean.hasRecipe(for: .drip))
        #expect(espressoBean.pinnedAt == Date(timeIntervalSince1970: 300))
        #expect(try store.count(Recipe.self) == 2)
    }

    @Test func mergesSameNamedBeansWithoutARoastery() throws {
        let store = try TestStore()
        let first = Bean(name: "Kenya", colorName: "Grass", createdAt: Date(timeIntervalSince1970: 100))
        let second = Bean(name: "Kenya", colorName: "Lemon", createdAt: Date(timeIntervalSince1970: 200))
        let withRoastery = Bean(name: "Kenya", colorName: "Grape")
        let roastery = Roastery(name: "Onyx")
        [first, second, withRoastery].forEach { store.context.insert($0) }
        store.context.insert(roastery)
        withRoastery.roastery = roastery
        try store.context.save()

        #expect(try DuplicateMerger.merge(in: store.context))
        let names = try store.all(Bean.self).map { "\($0.name)|\($0.roasteryName ?? "-")" }.sorted()
        #expect(names == ["Kenya|-", "Kenya|Onyx"])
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

    /// Two devices saving the same drip recipe before syncing leave two full sets of steps.
    @Test func keepsOneStepPerPosition() throws {
        let store = try TestStore()
        try store.addSampleData()
        let recipe = try #require(try store.all(Recipe.self).first { $0.tool?.name == "V60" })
        for (position, grams) in [(0, 45.0), (1, 105.0), (2, 100.0)] {
            let copy = PourStep(position: position, grams: grams, seconds: 30)
            store.context.insert(copy)
            copy.recipe = recipe
        }
        try store.context.save()

        // Screens show one step per position before the merge runs.
        #expect(recipe.sortedPours.map(\.position) == [0, 1, 2])
        #expect(recipe.totalWater == 250)

        #expect(try DuplicateMerger.merge(in: store.context))
        #expect(try store.count(PourStep.self) == 3)
        #expect(recipe.sortedPours.map(\.title) == ["Bloom", "1st Pour", "2nd Pour"])
        #expect(try DuplicateMerger.merge(in: store.context) == false)
    }
}

@MainActor
@Suite struct SharedGrinderTests {

    @Test func dripUsesTheEspressoGrinderAndOnlyNeedsADripper() throws {
        let store = try TestStore()
        let model = store.model
        #expect(model.addFirstEquipment(grinder: "DF64", tool: "Linea Mini", mode: .espresso))
        // A blank grinder name means "use the one I have".
        #expect(model.addFirstEquipment(grinder: "", tool: "V60", mode: .drip))

        let grinders = try store.all(Grinder.self)
        #expect(grinders.count == 1)
        #expect(model.current(.grinder, in: grinders, mode: .drip)?.name == "DF64")
        #expect(model.current(.tool, in: try store.all(Tool.self).filter { $0.mode == .drip }, mode: .drip)?.name == "V60")
    }

    @Test func eachModeKeepsItsOwnGrinderFromTheSharedList() throws {
        let store = try TestStore()
        let model = store.model
        #expect(model.addFirstEquipment(grinder: "Niche", tool: "Linea Mini", mode: .espresso))
        #expect(model.addFirstEquipment(grinder: "C40", tool: "V60", mode: .drip))
        // Added from Settings: shared, but no mode switches to it.
        #expect(model.addGrinder(named: "Ode", mode: nil, select: false))

        let grinders = try store.all(Grinder.self)
        #expect(grinders.count == 3)
        #expect(model.current(.grinder, in: grinders, mode: .espresso)?.name == "Niche")
        #expect(model.current(.grinder, in: grinders, mode: .drip)?.name == "C40")
    }

    @Test func aRecipeTakesItsModeFromTheMachineOrDripper() throws {
        let store = try TestStore()
        let model = store.model
        #expect(model.addFirstEquipment(grinder: "DF64", tool: "Linea Mini", mode: .espresso))
        #expect(model.addFirstEquipment(grinder: "", tool: "V60", mode: .drip))
        #expect(model.addBean(name: "Hair Bender", colorName: "Dark Red", roastDate: nil))
        let bean = try #require(try store.all(Bean.self).first)
        let grinder = try #require(try store.all(Grinder.self).first)
        let dripper = try #require(try store.all(Tool.self).first { $0.mode == .drip })

        let drip = RecipeDraft(dose: 15, grind: "22", yieldGrams: nil, targetShotSeconds: nil, waterTemperatureCelsius: 93, notes: "", pours: [PourDraft(position: 0, grams: 45, seconds: 30)])
        #expect(model.saveRecipe(drip, editing: nil, bean: bean, grinder: grinder, tool: dripper) != nil)
        #expect(bean.hasRecipe(for: .drip))
        #expect(!bean.hasRecipe(for: .espresso))
    }
}

@MainActor
@Suite struct GrindLevelTests {

    @Test func savesOneValue() throws {
        let store = try TestStore()
        let (bean, grinder, tool) = try store.addSampleData()
        let draft = RecipeDraft(dose: 18, grind: "14", yieldGrams: 36, targetShotSeconds: 28, waterTemperatureCelsius: nil, notes: "", pours: [])
        let recipe = try #require(store.model.saveRecipe(draft, editing: nil, bean: bean, grinder: grinder, tool: tool))
        // The high end repeats the value, so older versions still show something sensible.
        #expect(recipe.grindLow == "14")
        #expect(recipe.grindHigh == "14")
        #expect(recipe.grindText == "14")
        #expect(!recipe.hasGrindRange)
    }

    @Test func oldRangesStillShowUntilEdited() {
        let recipe = Recipe()
        recipe.grindLow = "13"
        recipe.grindHigh = "15"
        #expect(recipe.grindText == "13 \u{2013} 15")
        #expect(recipe.hasGrindRange)

        recipe.grindHigh = ""
        #expect(recipe.grindText == "13")
    }
}


// MARK: - Text and numbers, edge cases

@Suite struct TextEdgeCaseTests {

    @Test func numbersRejectNonFiniteAndNegativeValues() {
        #expect(NumberText.double("inf") == nil)
        #expect(NumberText.double("nan") == nil)
        #expect(NumberText.double("-5") == nil)
        #expect(NumberText.double("   ") == nil)
        #expect(NumberText.double(" 7 ") == 7)
        #expect(NumberText.double("0") == 0)
        #expect(NumberText.double("١٨٫٥") == 18.5)
    }

    @Test func wholeNumbersHaveALimit() {
        #expect(NumberText.wholeNumber("1000000") == 1_000_000)
        #expect(NumberText.wholeNumber("1000001") == nil)
        #expect(NumberText.wholeNumber("0") == 0)
        #expect(NumberText.wholeNumber("30.0") == 30)
    }

    @Test func formattingRoundsToTwoDecimals() {
        #expect(NumberText.format(0.1 + 0.2) == "0.3")
        #expect(NumberText.format(18.256) == "18.26")
        #expect(NumberText.format(18.0049) == "18")
        #expect(NumberText.format(0) == "0")
        #expect(NumberText.ratio(16.666) == "1:16.7")
        #expect(NumberText.ratio(2.04) == "1:2")
    }

    @Test func limitCountsCharactersAsPeopleSeeThem() {
        #expect(TextHelper.limitChars("abcdef", limit: 3) == "abc")
        #expect(TextHelper.limitChars("abc", limit: 3) == "abc")
        #expect(TextHelper.limitChars("", limit: 3) == "")
        #expect(TextHelper.limitChars("☕️☕️", limit: 1) == "☕️")
        #expect(TextHelper.limitChars("Café", limit: 4) == "Café")
    }

    @Test func blankMeansOnlySpaces() {
        #expect(TextHelper.isBlank(""))
        #expect(TextHelper.isBlank("  \n\t"))
        #expect(!TextHelper.isBlank(" a "))
    }

    @Test func lowercasesOnlyTheFirstLetter() {
        #expect("Add a bean".lowercasedFirst == "add a bean")
        #expect("Open a bean to add equipment".lowercasedFirst == "open a bean to add equipment")
        #expect("".lowercasedFirst == "")
    }
}

// MARK: - Temperature units

@Suite struct TemperatureTests {

    @Test func theChoiceInSettingsWins() {
        #expect(TemperatureText.usesFahrenheit(choice: "fahrenheit", deviceUnit: "Celsius", region: .metric))
        #expect(!TemperatureText.usesFahrenheit(choice: "celsius", deviceUnit: "Fahrenheit", region: .us))
    }

    @Test func withoutAChoiceItFollowsTheIPhoneThenTheRegion() {
        #expect(TemperatureText.usesFahrenheit(choice: nil, deviceUnit: "Fahrenheit", region: .metric))
        #expect(!TemperatureText.usesFahrenheit(choice: nil, deviceUnit: "Celsius", region: .us))
        #expect(TemperatureText.usesFahrenheit(choice: nil, deviceUnit: nil, region: .us))
        #expect(!TemperatureText.usesFahrenheit(choice: nil, deviceUnit: nil, region: .metric))
        #expect(!TemperatureText.usesFahrenheit(choice: nil, deviceUnit: nil, region: .uk))
        // An unknown saved value is ignored.
        #expect(TemperatureText.usesFahrenheit(choice: "kelvin", deviceUnit: nil, region: .us))
    }

    @Test func convertsAndFormats() {
        #expect(TemperatureText.celsius(fromDisplayed: 212, fahrenheit: true) == 100)
        #expect(TemperatureText.celsius(fromDisplayed: 93, fahrenheit: false) == 93)
        #expect(TemperatureText.displayed(fromCelsius: 93, fahrenheit: true) == 199.4)
        #expect(TemperatureText.displayed(fromCelsius: 93, fahrenheit: false) == 93)
        #expect(TemperatureText.displayed(fromCelsius: 92.25, fahrenheit: false) == 92.3)
        #expect(TemperatureText.format(celsius: 93, fahrenheit: false) == "93°C")
        #expect(TemperatureText.format(celsius: 93, fahrenheit: true) == "199.4°F")
        #expect(TemperatureText.format(celsius: 100, fahrenheit: true) == "212°F")
        #expect(TemperatureText.symbol(fahrenheit: true) == "°F")
        #expect(TemperatureText.symbol(fahrenheit: false) == "°C")
    }

    @Test func shownFahrenheitConvertsBackWithinRounding() {
        for tenths in 700...1000 {
            let celsius = Double(tenths) / 10
            let shown = TemperatureText.displayed(fromCelsius: celsius, fahrenheit: true)
            let back = TemperatureText.celsius(fromDisplayed: shown, fahrenheit: true)
            #expect(abs(back - celsius) < 0.06, "\(celsius)°C showed as \(shown)°F")
        }
    }
}

// MARK: - Pour steps

@MainActor
@Suite struct PourStepTests {

    @Test func titlesUseCorrectOrdinals() {
        let expected = [0: "Bloom", 1: "1st Pour", 2: "2nd Pour", 3: "3rd Pour", 4: "4th Pour",
                        11: "11th Pour", 12: "12th Pour", 13: "13th Pour",
                        21: "21st Pour", 22: "22nd Pour", 23: "23rd Pour", 101: "101st Pour", 111: "111th Pour"]
        for (position, title) in expected {
            #expect(PourStep.title(for: position) == title)
            #expect(PourStep(position: position, grams: 1, seconds: 1).title == title)
        }
    }

    @Test func timerNamesAreWords() {
        let names = (0...6).map { PourStep(position: $0, grams: 1, seconds: 1) }
        #expect(names.map(\.promptName) == ["bloom", "first pour", "second pour", "third pour", "fourth pour", "fifth pour", "6th pour"])
        #expect(names.map(\.timerName) == ["Bloom", "First pour", "Second pour", "Third pour", "Fourth pour", "Fifth pour", "6th pour"])
        #expect(PourStep(position: 21, grams: 1, seconds: 1).promptName == "21st pour")
    }

    @Test func onePerPositionKeepsTheLowestIDAndSorts() {
        let a = PourStep(position: 1, grams: 10, seconds: 1)
        let b = PourStep(position: 1, grams: 20, seconds: 1)
        let bloom = PourStep(position: 0, grams: 5, seconds: 1)
        a.uuid = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
        b.uuid = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let kept = PourStep.onePerPosition([a, b, bloom])
        #expect(kept.map(\.position) == [0, 1])
        #expect(kept[1].grams == 20)
        // The same answer whatever the order, as every device must agree.
        #expect(PourStep.onePerPosition([b, bloom, a]).map(\.grams) == [5, 20])
        #expect(PourStep.onePerPosition([]).isEmpty)
    }

    @Test func deletedStepsDontCount() throws {
        let store = try TestStore()
        let recipe = Recipe()
        store.context.insert(recipe)
        recipe.dose = 10
        for (position, grams) in [(0, 30.0), (1, 70.0)] {
            let step = PourStep(position: position, grams: grams, seconds: 10)
            store.context.insert(step)
            step.recipe = recipe
        }
        try store.context.save()
        let pour = try #require(recipe.sortedPours.last)
        store.context.delete(pour)
        try store.context.save()
        #expect(recipe.sortedPours.map(\.position) == [0])
        #expect(recipe.totalWater == 30)
        #expect(recipe.ratio(for: .drip) == 3)
    }

    @Test func ratioNeedsADoseAndAYield() throws {
        let store = try TestStore()
        let recipe = Recipe()
        store.context.insert(recipe)
        recipe.yieldGrams = 36
        #expect(recipe.ratio(for: .espresso) == nil)
        recipe.dose = 18
        recipe.yieldGrams = 0
        #expect(recipe.ratio(for: .espresso) == nil)
    }

    @Test func grindRangesFromOlderVersions() {
        let recipe = Recipe()
        recipe.grindLow = "13"
        recipe.grindHigh = "15"
        #expect(recipe.grindText == "13 \u{2013} 15")
        #expect(recipe.hasGrindRange)
        recipe.grindHigh = " "
        #expect(recipe.grindText == "13")
        #expect(!recipe.hasGrindRange)
    }
}

// MARK: - The recipe form

@MainActor
@Suite struct RecipeFormTests {

    private func dripForm(_ rows: [(String, String)] = []) -> RecipeForm {
        var form = RecipeForm()
        form.dose = "15"
        form.grind = "20"
        for (index, row) in rows.enumerated() {
            form.rows[index] = .init(grams: row.0, seconds: row.1)
        }
        return form
    }

    @Test func emptyRequiredFieldsKeepSaveOffWithoutAMessage() {
        var form = RecipeForm()
        #expect(form.validate(mode: .espresso, fahrenheit: false).draft == nil)
        #expect(form.validate(mode: .espresso, fahrenheit: false).message == nil)
        form.dose = "18"
        #expect(form.validate(mode: .espresso, fahrenheit: false).message == nil)
        form.grind = "  "
        #expect(form.validate(mode: .espresso, fahrenheit: false).draft == nil)
        form.grind = "12"
        // Espresso also needs the extraction.
        #expect(form.validate(mode: .espresso, fahrenheit: false).draft == nil)
        #expect(form.validate(mode: .espresso, fahrenheit: false).message == nil)
        // Drip doesn't.
        #expect(form.validate(mode: .drip, fahrenheit: false).draft != nil)
    }

    @Test func badNumbersSayWhatToFix() {
        var form = RecipeForm()
        form.grind = "12"
        form.yieldGrams = "36"
        form.dose = "abc"
        #expect(form.validate(mode: .espresso, fahrenheit: false).message == "Enter the beans as a number of grams.")
        form.dose = "0"
        #expect(form.validate(mode: .espresso, fahrenheit: false).message == "Enter the beans as a number of grams.")
        form.dose = "18"
        form.yieldGrams = "0"
        #expect(form.validate(mode: .espresso, fahrenheit: false).message == "Enter the extraction as a number of grams.")
        form.yieldGrams = "x"
        #expect(form.validate(mode: .espresso, fahrenheit: false).message == "Enter the extraction as a number of grams.")
        form.yieldGrams = "36"
        form.shotTime = "27.5"
        #expect(form.validate(mode: .espresso, fahrenheit: false).message == "Enter the shot time in whole seconds.")
    }

    @Test func anEspressoRecipe() throws {
        var form = RecipeForm()
        form.dose = "18,5"
        form.grind = " 12 "
        form.yieldGrams = "37"
        form.shotTime = ""
        form.notes = "  Grind finer  \n"
        // Pour rows don't belong to espresso.
        form.rows[0] = .init(grams: "30", seconds: "20")
        let draft = try #require(form.validate(mode: .espresso, fahrenheit: false).draft)
        #expect(draft == RecipeDraft(dose: 18.5, grind: "12", yieldGrams: 37, targetShotSeconds: nil,
                                     waterTemperatureCelsius: nil, notes: "Grind finer", pours: []))
    }

    @Test func aDripRecipeNumbersPoursWithoutGaps() throws {
        // Bloom, then pours typed in rows 2 and 4 with rows 1 and 3 left empty.
        let form = dripForm([("30", "40"), ("", ""), ("100", "30"), (" ", ""), ("120", "45")])
        let draft = try #require(form.validate(mode: .drip, fahrenheit: false).draft)
        #expect(draft.pours == [
            PourDraft(position: 0, grams: 30, seconds: 40),
            PourDraft(position: 1, grams: 100, seconds: 30),
            PourDraft(position: 2, grams: 120, seconds: 45)
        ])
        #expect(draft.yieldGrams == nil)
        #expect(draft.waterTemperatureCelsius == nil)
    }

    @Test func withoutABloomPoursStartAtOne() throws {
        let form = dripForm([("", ""), ("100", "30")])
        let draft = try #require(form.validate(mode: .drip, fahrenheit: false).draft)
        #expect(draft.pours.map(\.position) == [1])
    }

    @Test func eachPourNeedsBothNumbers() {
        #expect(dripForm([("30", "")]).validate(mode: .drip, fahrenheit: false).message == "Enter both grams and time for each pour.")
        #expect(dripForm([("", "30")]).validate(mode: .drip, fahrenheit: false).message == "Enter both grams and time for each pour.")
        #expect(dripForm([("abc", "30")]).validate(mode: .drip, fahrenheit: false).message == "Enter each pour as a number of grams.")
        #expect(dripForm([("30", "2.5")]).validate(mode: .drip, fahrenheit: false).message == "Enter each time in whole seconds.")
    }

    @Test func waterTemperatureIsCheckedInTheUnitShown() throws {
        var form = dripForm()
        form.temperature = "hot"
        #expect(form.validate(mode: .drip, fahrenheit: false).message == "Enter the water temperature as a number.")
        form.temperature = "111"
        #expect(form.validate(mode: .drip, fahrenheit: false).message == "The water temperature looks too high.")
        form.temperature = "231"
        #expect(form.validate(mode: .drip, fahrenheit: true).message == "The water temperature looks too high.")
        // Below freezing in Fahrenheit is too low, not too high.
        form.temperature = "20"
        #expect(form.validate(mode: .drip, fahrenheit: true).message == "The water temperature looks too low.")
        form.temperature = "110"
        #expect(form.validate(mode: .drip, fahrenheit: false).draft?.waterTemperatureCelsius == 110)
        form.temperature = "212"
        #expect(form.validate(mode: .drip, fahrenheit: true).draft?.waterTemperatureCelsius == 100)
        form.temperature = "199.4"
        let celsius = try #require(form.validate(mode: .drip, fahrenheit: true).draft?.waterTemperatureCelsius)
        #expect(abs(celsius - 93) < 0.001)
        form.temperature = ""
        #expect(form.validate(mode: .drip, fahrenheit: true).draft?.waterTemperatureCelsius == nil)
    }

    @Test func loadingARecipeFillsTheForm() throws {
        let store = try TestStore()
        let recipe = Recipe()
        store.context.insert(recipe)
        recipe.dose = 15
        recipe.grindLow = "20"
        recipe.grindHigh = "22"
        recipe.waterTemperatureCelsius = 93
        recipe.notes = "Swirl"
        for (position, grams, seconds) in [(0, 30.0, 40), (1, 100.0, 30), (2, 120.5, 45)] {
            let step = PourStep(position: position, grams: grams, seconds: seconds)
            store.context.insert(step)
            step.recipe = recipe
        }
        try store.context.save()

        let form = RecipeForm(recipe: recipe, fahrenheit: true)
        #expect(form.dose == "15")
        #expect(form.grind == "20")
        #expect(form.oldGrindRange == "20 \u{2013} 22")
        #expect(form.temperature == "199.4")
        #expect(form.notes == "Swirl")
        #expect(form.rows.count == RecipeForm.startingRows)
        #expect(form.rows[0] == .init(grams: "30", seconds: "40"))
        #expect(form.rows[2] == .init(grams: "120.5", seconds: "45"))
        #expect(form.rows[3] == .init())
        // Saving keeps the single grind value.
        #expect(form.validate(mode: .drip, fahrenheit: true).draft?.grind == "20")
    }

    /// Opening and saving a recipe without touching the temperature must not change it,
    /// though the shown value is rounded.
    @Test func anUntouchedTemperatureKeepsItsExactValue() throws {
        let store = try TestStore()
        let recipe = Recipe()
        store.context.insert(recipe)
        recipe.dose = 15
        recipe.grindLow = "20"
        recipe.waterTemperatureCelsius = 92.3
        try store.context.save()

        for fahrenheit in [true, false] {
            var form = RecipeForm(recipe: recipe, fahrenheit: fahrenheit)
            #expect(form.validate(mode: .drip, fahrenheit: fahrenheit).draft?.waterTemperatureCelsius == 92.3)
            // A changed value is converted as typed.
            form.temperature = fahrenheit ? "212" : "95"
            #expect(form.validate(mode: .drip, fahrenheit: fahrenheit).draft?.waterTemperatureCelsius == (fahrenheit ? 100 : 95))
        }
    }

    @Test func aRecipeWithManyPoursGetsMoreRows() throws {
        let store = try TestStore()
        let recipe = Recipe()
        store.context.insert(recipe)
        for position in 0...8 {
            let step = PourStep(position: position, grams: 10, seconds: 5)
            store.context.insert(step)
            step.recipe = recipe
        }
        try store.context.save()
        let form = RecipeForm(recipe: recipe, fahrenheit: false)
        #expect(form.rows.count == 9)
        #expect(RecipeForm.rowTitle(8) == "8th Pour:")
    }

    @Test func rowTitles() {
        #expect(RecipeForm.rowTitle(0) == "Bloom:")
        #expect(RecipeForm.rowTitle(1) == "1st Pour:")
        #expect(RecipeForm.rowTitle(5) == "5th Pour:")
        #expect(RecipeForm.rowTitle(21) == "21st Pour:")
    }
}

// MARK: - Brew timer steps

@MainActor
@Suite struct BrewPhaseTests {

    private let now = Date(timeIntervalSince1970: 1_000_000)

    @Test func eachStepShowsItsState() {
        #expect((0..<3).map { BrewPhase.idle.state(of: $0) } == [0, 0, 0])
        #expect((0..<3).map { BrewPhase.prompt(1).state(of: $0) } == [2, 0, 0])
        #expect((0..<3).map { BrewPhase.running(1, end: now).state(of: $0) } == [2, 1, 0])
        #expect((0..<3).map { BrewPhase.finished.state(of: $0) } == [2, 2, 2])
    }

    @Test func runningEndsAfterTheStepsSeconds() {
        #expect(BrewPhase.running(2, seconds: 30, now: now) == .running(2, end: now.addingTimeInterval(30)))
        #expect(BrewPhase.running(0, seconds: 0, now: now) == .running(0, end: now))
        #expect(BrewPhase.running(0, seconds: -5, now: now) == .running(0, end: now))
    }

    @Test func afterAStepTheNextOneStartsOnItsOwn() {
        let seconds = [30, 60, 45]
        // Timed from when the last one ended, not from when the app noticed.
        #expect(BrewPhase.after(step: 0, endedAt: now, seconds: seconds, now: now.addingTimeInterval(0.2))
                == .running(1, end: now.addingTimeInterval(60)))
        #expect(BrewPhase.after(step: 1, endedAt: now, seconds: seconds, now: now)
                == .running(2, end: now.addingTimeInterval(45)))
        #expect(BrewPhase.after(step: 2, endedAt: now, seconds: seconds, now: now) == .finished)
        #expect(BrewPhase.after(step: 0, endedAt: now, seconds: [30], now: now) == .finished)
    }

    @Test func stepsThatRanOutInTheBackgroundAreSkipped() {
        let seconds = [30, 60, 45]
        // Back 70 seconds after the bloom ended: the first pour is over, the second has 35 left.
        #expect(BrewPhase.after(step: 0, endedAt: now, seconds: seconds, now: now.addingTimeInterval(70))
                == .running(2, end: now.addingTimeInterval(105)))
        // Back after every pour is over.
        #expect(BrewPhase.after(step: 0, endedAt: now, seconds: seconds, now: now.addingTimeInterval(200)) == .finished)
    }

    @Test func secondsLeftRoundUpAndStopAtZero() {
        #expect(BrewPhase.secondsLeft(until: now.addingTimeInterval(29.2), now: now) == 30)
        #expect(BrewPhase.secondsLeft(until: now.addingTimeInterval(30), now: now) == 30)
        #expect(BrewPhase.secondsLeft(until: now.addingTimeInterval(0.01), now: now) == 1)
        #expect(BrewPhase.secondsLeft(until: now, now: now) == 0)
        #expect(BrewPhase.secondsLeft(until: now.addingTimeInterval(-3), now: now) == 0)
    }

    @Test func gramsBeforeAStep() {
        let steps = [30.0, 100, 120].enumerated().map { PourStep(position: $0.offset, grams: $0.element, seconds: 10) }
        #expect(BrewPhase.grams(before: 0, in: steps) == 0)
        #expect(BrewPhase.grams(before: 2, in: steps) == 130)
        #expect(BrewPhase.grams(before: 3, in: steps) == 250)
        #expect(BrewPhase.grams(before: 9, in: steps) == 250)
        #expect(BrewPhase.grams(before: -1, in: steps) == 0)
    }

    @Test func theRingFillsOneSecondAhead() {
        // Waiting for the tap: nothing poured yet.
        #expect(BrewPhase.pouredAmount(before: 30, grams: 100, seconds: 10, remaining: nil) == 30)
        // The first second already shows one second's worth.
        #expect(BrewPhase.pouredAmount(before: 30, grams: 100, seconds: 10, remaining: 10) == 40)
        #expect(BrewPhase.pouredAmount(before: 30, grams: 100, seconds: 10, remaining: 1) == 130)
        #expect(BrewPhase.pouredAmount(before: 30, grams: 100, seconds: 10, remaining: 0) == 130)
        // Never outside the step.
        #expect(BrewPhase.pouredAmount(before: 30, grams: 100, seconds: 10, remaining: 15) == 30)
        #expect(BrewPhase.pouredAmount(before: 30, grams: 100, seconds: 0, remaining: 0) == 30)
    }

    @Test func clockText() {
        #expect(BrewTimerView.clock(0) == "0:00")
        #expect(BrewTimerView.clock(59) == "0:59")
        #expect(BrewTimerView.clock(74) == "1:14")
        #expect(BrewTimerView.clock(600) == "10:00")
        #expect(BrewTimerView.clock(3599) == "59:59")
    }
}

// MARK: - Setup checklist and screens' rules

@MainActor
@Suite struct SetupTests {

    @Test func checklistStepsFollowWhatsSaved() {
        let none = SetupSteps(hasBean: false, hasEquipment: false, hasRecipe: false)
        #expect(none.all.count == 4)
        #expect(none.doneCount == 0)
        #expect(none.nextIndex == 0)

        let bean = SetupSteps(hasBean: true, hasEquipment: false, hasRecipe: false)
        #expect(bean.doneCount == 1)
        #expect(bean.nextIndex == 1)
        #expect(bean.all[1].next == "Open a bean to add equipment")

        let recipe = SetupSteps(hasBean: true, hasEquipment: true, hasRecipe: true)
        #expect(recipe.doneCount == 3)
        // Brewing is never marked done here: the finish screen ends the checklist instead.
        #expect(recipe.nextIndex == 3)
        #expect(recipe.all[3].title == "Brew with the timer")

        // A recipe from sync before any equipment still counts on its own.
        let odd = SetupSteps(hasBean: true, hasEquipment: false, hasRecipe: true)
        #expect(odd.doneCount == 2)
        #expect(odd.nextIndex == 1)
    }

    @Test func equipmentSetupAsksOnlyForWhatsMissing() {
        #expect(EquipmentSetupView.title(mode: .espresso, needsGrinder: true, needsTool: true) == "Add your grinder and espresso machine")
        #expect(EquipmentSetupView.title(mode: .drip, needsGrinder: true, needsTool: true) == "Add your grinder and dripper")
        #expect(EquipmentSetupView.title(mode: .drip, needsGrinder: true, needsTool: false) == "Add your grinder")
        #expect(EquipmentSetupView.title(mode: .drip, needsGrinder: false, needsTool: true) == "Add your dripper")
        #expect(EquipmentSetupView.detail(needsGrinder: false, needsTool: true, existingGrinder: "DF64")
                == "You only need to do this once. Every bean uses it, with your DF64 grinder.")
        #expect(EquipmentSetupView.detail(needsGrinder: true, needsTool: true, existingGrinder: nil).contains("Every bean uses them"))

        #expect(!EquipmentSetupView.canSave(needsGrinder: true, grinder: " ", needsTool: true, tool: "V60"))
        #expect(!EquipmentSetupView.canSave(needsGrinder: true, grinder: "C40", needsTool: true, tool: ""))
        #expect(EquipmentSetupView.canSave(needsGrinder: true, grinder: "C40", needsTool: true, tool: "V60"))
        #expect(EquipmentSetupView.canSave(needsGrinder: false, grinder: "", needsTool: true, tool: "V60"))
        #expect(EquipmentSetupView.canSave(needsGrinder: true, grinder: "C40", needsTool: false, tool: ""))
    }

    @Test func roasterySuggestions() {
        let known = ["Onyx", "Stumptown", "Café Grumpy", "Sey"]
        #expect(EditBeanView.suggestions(typed: "", known: known) == known)
        #expect(EditBeanView.suggestions(typed: "stu", known: known) == ["Stumptown"])
        // Accents and case don't matter.
        #expect(EditBeanView.suggestions(typed: "cafe", known: known) == ["Café Grumpy"])
        // Typed in full: nothing left to suggest.
        #expect(EditBeanView.suggestions(typed: " stumptown ", known: known).isEmpty)
        #expect(EditBeanView.suggestions(typed: "zzz", known: known).isEmpty)
        let many = (1...12).map { "Roastery \($0)" }
        #expect(EditBeanView.suggestions(typed: "", known: many).count == 8)
    }

    @Test func duplicateBeanMessagesNameTheProblem() {
        #expect(EditBeanView.duplicateMessage(roasteryName: " ").contains("no roastery"))
        #expect(EditBeanView.duplicateMessage(roasteryName: "Onyx").contains("from this roastery"))
    }

    @Test func savingAnUnchangedBeanDoesNothing() throws {
        let store = try TestStore()
        let roastDate = Date(timeIntervalSince1970: 1_700_000_000)
        #expect(store.model.addBean(name: "Geometry", colorName: "Grape", roastDate: roastDate, roasteryName: "Onyx"))
        let bean = try #require(try store.all(Bean.self).first)
        #expect(EditBeanView.isUnchanged(bean, name: " Geometry ", colorName: "Grape", roastDate: roastDate, roasteryName: "Onyx "))
        #expect(!EditBeanView.isUnchanged(bean, name: "Geometry", colorName: "Lemon", roastDate: roastDate, roasteryName: "Onyx"))
        #expect(!EditBeanView.isUnchanged(bean, name: "Geometry", colorName: "Grape", roastDate: nil, roasteryName: "Onyx"))
        #expect(!EditBeanView.isUnchanged(bean, name: "Geometry", colorName: "Grape", roastDate: roastDate, roasteryName: ""))
    }

    @Test func renamingChecksForDuplicates() {
        let taken: (String) -> Bool = { CoffeeModel.cleanName($0) == "C40" }
        #expect(EditNameView.outcome(name: " DF64 ", initialName: "DF64", isDuplicate: taken) == .unchanged)
        #expect(EditNameView.outcome(name: "C40", initialName: "DF64", isDuplicate: taken) == .duplicate)
        #expect(EditNameView.outcome(name: "Niche", initialName: "DF64", isDuplicate: taken) == .save)
        // Only the case changes: it's saved, not called a duplicate of itself.
        #expect(EditNameView.outcome(name: "df64", initialName: "DF64", isDuplicate: taken) == .save)
        // Adding a new item starts from an empty name.
        #expect(EditNameView.outcome(name: "Niche", initialName: "", isDuplicate: taken) == .save)
    }

    @Test func deleteAllSentenceIgnoresCaseAndEndsOnly() {
        #expect(DeleteAllDataView.matchesPhrase("  i agree to delete all data \n"))
        #expect(!DeleteAllDataView.matchesPhrase("I agree  to delete all data"))
        #expect(!DeleteAllDataView.matchesPhrase("I agree to delete all"))
    }
}

// MARK: - Equipment lists

@MainActor
@Suite struct EquipmentRuleTests {

    @Test func recipeCounts() {
        #expect(EquipmentRules.recipeCountText(0) == "No recipes yet")
        #expect(EquipmentRules.recipeCountText(1) == "1 recipe")
        #expect(EquipmentRules.recipeCountText(12) == "12 recipes")
    }

    @Test func settingsShowsWhichModesUseAGrinder() throws {
        let store = try TestStore()
        let model = store.model
        #expect(model.addGrinder(named: "DF64", mode: .espresso))
        #expect(model.addGrinder(named: "Ode", mode: .drip, select: false))
        let grinders = try store.all(Grinder.self).sorted { $0.name < $1.name }
        let df64 = grinders[0], ode = grinders[1]

        // Drip hasn't picked one, so it uses espresso's.
        #expect(EquipmentRules.usage(of: df64, kind: .grinder, in: grinders, mode: nil, model: model) == "In use for espresso and drip")
        #expect(EquipmentRules.usage(of: ode, kind: .grinder, in: grinders, mode: nil, model: model) == nil)
        model.select(.grinder, ode.uuid, mode: .drip)
        #expect(EquipmentRules.usage(of: df64, kind: .grinder, in: grinders, mode: nil, model: model) == "In use for espresso")
        #expect(EquipmentRules.usage(of: ode, kind: .grinder, in: grinders, mode: nil, model: model) == "In use for drip")
        // Inside a bean, the checkmark shows this instead.
        #expect(EquipmentRules.usage(of: ode, kind: .grinder, in: grinders, mode: .drip, model: model) == nil)
    }

    @Test func currentOrUsedItemsCantBeDeleted() throws {
        let store = try TestStore()
        let model = store.model
        #expect(model.addGrinder(named: "DF64", mode: .espresso))
        #expect(model.addGrinder(named: "Ode", mode: .espresso, select: false))
        let grinders = try store.all(Grinder.self).sorted { $0.name < $1.name }
        let df64 = grinders[0], ode = grinders[1]

        let current = EquipmentRules.deleteBlocker(for: df64, kind: .grinder, in: grinders, mode: nil, noun: "grinder", recipeCount: 0, model: model)
        #expect(current == "You cannot delete the current grinder.\nPlease select another grinder as your current grinder and try again.")
        #expect(EquipmentRules.deleteBlocker(for: ode, kind: .grinder, in: grinders, mode: nil, noun: "grinder", recipeCount: 0, model: model) == nil)
        #expect(EquipmentRules.deleteBlocker(for: ode, kind: .grinder, in: grinders, mode: .espresso, noun: "grinder", recipeCount: 1, model: model)
                == "You cannot delete this grinder because 1 recipe uses it.\nDelete those recipes first.")
        #expect(EquipmentRules.deleteBlocker(for: ode, kind: .grinder, in: grinders, mode: .espresso, noun: "grinder", recipeCount: 3, model: model)?
            .contains("3 recipes use it") == true)
    }
}

// MARK: - The model: checklist, selections, beans, and sync

@MainActor
@Suite struct ModelBehaviorTests {

    @Test func aNewUserSeesTheChecklistOnce() throws {
        let store = try TestStore()
        let model = store.model
        #expect(model.gettingStarted == .undecided)
        model.decideGettingStarted()
        #expect(model.gettingStarted == .showing)

        model.finishedBrew()
        #expect(model.gettingStarted == .allSet)
        // "You're all set" lasts until the app restarts.
        #expect(store.reopen().gettingStarted == .done)
    }

    @Test func closingTheChecklistIsRemembered() throws {
        let store = try TestStore()
        store.model.decideGettingStarted()
        store.model.closeGettingStarted()
        #expect(store.model.gettingStarted == .done)
        let reopened = store.reopen()
        reopened.decideGettingStarted()
        #expect(reopened.gettingStarted == .done)
        // A brew after closing it doesn't bring it back.
        reopened.finishedBrew()
        #expect(reopened.gettingStarted == .done)
    }

    @Test func someoneWithRecipesSkipsTheChecklist() throws {
        let store = try TestStore()
        try store.addSampleData()
        let reopened = store.reopen()
        reopened.decideGettingStarted()
        #expect(reopened.gettingStarted == .done)
    }

    @Test func recipesFromAnotherDeviceEndTheChecklist() throws {
        let store = try TestStore()
        store.model.decideGettingStarted()
        // A recipe arrives through iCloud, not saved here.
        let recipe = Recipe()
        store.context.insert(recipe)
        try store.context.save()
        store.model.checkSyncedRecipes()
        #expect(store.model.gettingStarted == .done)
    }

    @Test func yourOwnFirstRecipeKeepsTheChecklistGoing() throws {
        let store = try TestStore()
        store.model.decideGettingStarted()
        try store.addSampleData()
        store.model.checkSyncedRecipes()
        #expect(store.model.gettingStarted == .showing)
    }

    @Test func aBackupWithoutRecipesKeepsTheChecklist() throws {
        let source = try TestStore()
        #expect(source.model.addBean(name: "Kenya", colorName: "Grass", roastDate: nil))
        let backup = try BackupService.decode(try BackupService.encode(
            try BackupService.makeBackup(from: source.context, settings: .init(currentMode: "drip", selections: []))))
        #expect(!backup.hasRecipes)

        let target = try TestStore()
        target.model.decideGettingStarted()
        #expect(target.model.restore(backup))
        #expect(target.model.gettingStarted == .showing)
        #expect(target.model.currentMode == .drip)
    }

    @Test func modeAndSelectionsSurviveARestart() throws {
        let store = try TestStore()
        store.model.currentMode = .drip
        #expect(store.model.addFirstEquipment(grinder: "C40", tool: "V60"))
        let grinder = try #require(try store.all(Grinder.self).first)
        let reopened = store.reopen()
        #expect(reopened.currentMode == .drip)
        #expect(reopened.selectedID(.grinder, mode: .drip) == grinder.uuid)
    }

    @Test func aModeWithoutAGrinderUsesTheOtherModesGrinder() throws {
        let store = try TestStore()
        let model = store.model
        #expect(model.addGrinder(named: "Ode", mode: .espresso, select: false))
        #expect(model.addGrinder(named: "DF64", mode: .espresso))
        let grinders = try store.all(Grinder.self).sorted { $0.name < $1.name }
        #expect(model.current(.grinder, in: grinders, mode: .drip)?.name == "DF64")
        // Machines and drippers belong to one mode, so choosing one doesn't choose for the other.
        #expect(model.addTool(named: "Flair", mode: .espresso))
        #expect(model.selectedID(.tool, mode: .espresso) != nil)
        #expect(model.selectedID(.tool, mode: .drip) == nil)
    }

    @Test func aDeletedCurrentItemFallsBackToTheFirst() throws {
        let store = try TestStore()
        let model = store.model
        #expect(model.addGrinder(named: "Ode", mode: .espresso))
        #expect(model.addGrinder(named: "DF64", mode: .espresso))
        let df64 = try #require(try store.all(Grinder.self).first { $0.name == "DF64" })
        #expect(model.delete(df64))
        let left = try store.all(Grinder.self)
        #expect(model.current(.grinder, in: left, mode: .espresso)?.name == "Ode")
        #expect(model.current(.grinder, in: [Grinder](), mode: .espresso) == nil)
    }

    @Test func addingFromSettingsDoesntChangeTheCurrentGrinder() throws {
        let store = try TestStore()
        #expect(store.model.addGrinder(named: "DF64", mode: .espresso))
        let first = store.model.selectedID(.grinder, mode: .espresso)
        #expect(store.model.addGrinder(named: "Ode", select: false))
        #expect(store.model.selectedID(.grinder, mode: .espresso) == first)
        #expect(store.model.addTool(named: "Flair", mode: .espresso))
        #expect(store.model.selectedID(.tool, mode: .espresso) != nil)
    }

    @Test func firstEquipmentNeedsSomethingToUse() throws {
        let store = try TestStore()
        store.model.currentMode = .drip
        // Blank names mean "use the one I have", but there is none.
        #expect(!store.model.addFirstEquipment(grinder: "", tool: "V60"))
        #expect(!store.model.addFirstEquipment(grinder: "C40", tool: " "))
        // Nothing half-saved.
        #expect(try store.count(Grinder.self) == 0)
        #expect(try store.count(Tool.self) == 0)
    }

    @Test func namesAreTrimmedAndComparedExactly() throws {
        let store = try TestStore()
        #expect(store.model.addGrinder(named: "  DF64 \n", mode: .espresso))
        let grinders = try store.all(Grinder.self)
        let df64 = try #require(grinders.first)
        #expect(df64.name == "DF64")
        #expect(store.model.isNameTaken(" DF64", in: grinders))
        #expect(!store.model.isNameTaken("DF64", in: grinders, excluding: df64))
        #expect(!store.model.isNameTaken("df64", in: grinders))
        #expect(store.model.rename(df64, to: " Niche Zero "))
        #expect(df64.name == "Niche Zero")
    }

    @Test func roasteryNamesAreSortedAndMatchedLoosely() throws {
        let store = try TestStore()
        let model = store.model
        for (bean, roastery) in [("A", "stumptown"), ("B", "Onyx"), ("C", "Café Grumpy"), ("D", "")] {
            #expect(model.addBean(name: bean, colorName: "Grape", roastDate: nil, roasteryName: roastery))
        }
        #expect(model.roasteryNames() == ["Café Grumpy", "Onyx", "stumptown"])
        #expect(model.roastery(named: " STUMPTOWN ")?.name == "stumptown")
        #expect(model.roastery(named: "") == nil)
        #expect(model.roastery(named: "Sey") == nil)
        // Typing a known roastery in another case reuses it.
        #expect(model.addBean(name: "E", colorName: "Grape", roastDate: nil, roasteryName: "ONYX"))
        #expect(try store.count(Roastery.self) == 3)
    }

    @Test func beanNamesAreCheckedWithinTheirRoastery() throws {
        let store = try TestStore()
        let model = store.model
        #expect(model.addBean(name: "Kenya", colorName: "Grape", roastDate: nil))
        #expect(model.isBeanNameTaken(" Kenya ", roasteryName: ""))
        // A roastery that doesn't exist yet can't hold one.
        #expect(!model.isBeanNameTaken("Kenya", roasteryName: "Sey"))
        let kenya = try #require(try store.all(Bean.self).first)
        #expect(!model.isBeanNameTaken("Kenya", roasteryName: "", excluding: kenya))
    }

    @Test func movingABeanRemovesItsEmptyOldRoastery() throws {
        let store = try TestStore()
        let model = store.model
        #expect(model.addBean(name: "Geometry", colorName: "Grape", roastDate: nil, roasteryName: "Onyx"))
        #expect(model.addBean(name: "Kenya", colorName: "Grass", roastDate: nil, roasteryName: "Sey"))
        #expect(model.addBean(name: "Colombia", colorName: "Lemon", roastDate: nil, roasteryName: "Sey"))
        let geometry = try #require(try store.all(Bean.self).first { $0.name == "Geometry" })
        #expect(model.updateBean(geometry, name: "Geometry", colorName: "Grape", roastDate: nil, roasteryName: "Sey"))
        #expect(model.roasteryNames() == ["Sey"])
        // Sey still has beans, so moving one away keeps it.
        let kenya = try #require(try store.all(Bean.self).first { $0.name == "Kenya" })
        #expect(model.updateBean(kenya, name: "Kenya", colorName: "Grass", roastDate: nil, roasteryName: ""))
        #expect(model.roasteryNames() == ["Sey"])
        #expect(kenya.roasteryName == nil)
    }

    @Test func deletingABeanDeletesItsRecipesAndEmptyRoastery() throws {
        let store = try TestStore()
        let (bean, _, _) = try store.addSampleData()
        #expect(store.model.deleteBean(bean))
        // Stumptown had only this bean; Onyx keeps its drip bean.
        #expect(store.model.roasteryNames() == ["Onyx"])
        #expect(try store.count(Recipe.self) == 1)
        #expect(try store.count(PourStep.self) == 3)
    }

    @Test func deletingARecipeDeletesItsPours() throws {
        let store = try TestStore()
        try store.addSampleData()
        let drip = try #require(try store.all(Recipe.self).first { $0.tool?.name == "V60" })
        #expect(store.model.delete(drip))
        #expect(try store.count(PourStep.self) == 0)
        #expect(try store.count(Recipe.self) == 1)
    }

    @Test func pinning() throws {
        let store = try TestStore()
        #expect(store.model.addBean(name: "Kenya", colorName: "Grass", roastDate: nil))
        let kenya = try #require(try store.all(Bean.self).first)
        #expect(store.model.setPinned(kenya, true))
        #expect(kenya.isPinned)
        #expect(store.model.setPinned(kenya, false))
        #expect(!kenya.isPinned)
    }

    @Test func aBeanOpensInItsOnlyMode() throws {
        let store = try TestStore()
        try store.addSampleData()
        let geometry = try #require(try store.all(Bean.self).first { $0.name == "Geometry" })
        let hairBender = try #require(try store.all(Bean.self).first { $0.name == "Hair Bender" })
        store.model.currentMode = .espresso
        #expect(store.model.startMode(for: geometry) == .drip)
        store.model.currentMode = .drip
        #expect(store.model.startMode(for: hairBender) == .espresso)
        #expect(store.model.addBean(name: "Kenya", colorName: "Grass", roastDate: nil))
        let kenya = try #require(try store.all(Bean.self).first { $0.name == "Kenya" })
        #expect(store.model.startMode(for: kenya) == .drip)
    }

    @Test func savingARecipeForAnExistingPairingUpdatesIt() throws {
        let store = try TestStore()
        let (bean, grinder, tool) = try store.addSampleData()
        let draft = RecipeDraft(dose: 20, grind: "11", yieldGrams: 40, targetShotSeconds: nil, waterTemperatureCelsius: nil, notes: "", pours: [])
        let saved = try #require(store.model.saveRecipe(draft, editing: nil, bean: bean, grinder: grinder, tool: tool))
        #expect(saved.dose == 20)
        #expect(try store.count(Recipe.self) == 2)
    }

    @Test func dataCountsAndEmptiness() throws {
        let store = try TestStore()
        #expect(store.model.isEmpty)
        try store.addSampleData()
        #expect(!store.model.isEmpty)
        #expect(store.model.dataCounts() == DataCounts(grinders: 2, machines: 1, drippers: 1, roasteries: 2, beans: 2, recipes: 2))
    }

    @Test func mergingRaisesTheDataGeneration() throws {
        let store = try TestStore()
        store.context.insert(Grinder(name: "DF64", mode: .espresso))
        store.context.insert(Grinder(name: "DF64", mode: .espresso))
        try store.context.save()
        let before = store.model.dataGeneration
        store.model.mergeDuplicates()
        #expect(store.model.dataGeneration == before + 1)
        store.model.mergeDuplicates()
        #expect(store.model.dataGeneration == before + 1)
    }

    @Test func recognizesICloudStorageFull() {
        #expect(CoffeeModel.isQuotaError(CKError(.quotaExceeded)))
        #expect(!CoffeeModel.isQuotaError(CKError(.networkFailure)))
        #expect(!CoffeeModel.isQuotaError(NSError(domain: "other", code: 1)))
        let partial = CKError(.partialFailure, userInfo: [
            CKPartialErrorsByItemIDKey: [CKRecord.ID(recordName: "a"): CKError(.quotaExceeded)]
        ])
        #expect(CoffeeModel.isQuotaError(partial))
        let otherPartial = CKError(.partialFailure, userInfo: [
            CKPartialErrorsByItemIDKey: [CKRecord.ID(recordName: "a"): CKError(.serverRecordChanged)]
        ])
        #expect(!CoffeeModel.isQuotaError(otherPartial))
    }
}

// MARK: - Beans and roasteries

@MainActor
@Suite struct BeanTests {

    @Test func roastAgeTextEdgeCases() {
        let calendar = Calendar(identifier: .gregorian)
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let bean = Bean(name: "Kenya", colorName: "Grass")
        #expect(bean.roastAgeText(now: now, calendar: calendar) == nil)
        // A roast date in the future reads as today, not a negative age.
        bean.roastDate = now.addingTimeInterval(3 * 86_400)
        #expect(bean.roastAgeText(now: now, calendar: calendar) == "Roasted today")
        bean.roastDate = now.addingTimeInterval(-86_400)
        #expect(bean.roastAgeText(now: now, calendar: calendar) == "1 day since roast")
    }

    @Test func searchIgnoresAccentsAndCase() throws {
        let store = try TestStore()
        #expect(store.model.addBean(name: "Señor Bean", colorName: "Grape", roastDate: nil, roasteryName: "Café Grumpy"))
        let bean = try #require(try store.all(Bean.self).first)
        #expect(bean.matches(search: "senor"))
        #expect(bean.matches(search: "CAFE"))
        #expect(bean.matches(search: "   "))
        #expect(!bean.matches(search: "onyx"))
    }

    @Test func pinnedBeansSortByMostRecentPin() {
        let older = Bean(name: "A", colorName: "Grape", createdAt: Date(timeIntervalSince1970: 100))
        let newer = Bean(name: "B", colorName: "Grape", createdAt: Date(timeIntervalSince1970: 200))
        older.pinnedAt = Date(timeIntervalSince1970: 500)
        newer.pinnedAt = Date(timeIntervalSince1970: 400)
        #expect([newer, older].sorted(by: Bean.homeOrder).map(\.name) == ["A", "B"])
        // Same time: the id decides, so the order never flickers.
        let twin = Bean(name: "C", colorName: "Grape", createdAt: Date(timeIntervalSince1970: 100))
        let plain = Bean(name: "D", colorName: "Grape", createdAt: Date(timeIntervalSince1970: 100))
        #expect([twin, plain].sorted(by: Bean.homeOrder).map(\.name) == [plain, twin].sorted(by: Bean.homeOrder).map(\.name))
    }

    @Test func theNewestRecipeWinsWhenSyncLeftTwo() throws {
        let store = try TestStore()
        let grinder = Grinder(name: "C40", mode: .drip)
        let tool = Tool(name: "V60", mode: .drip)
        let bean = Bean(name: "Kenya", colorName: "Grass")
        [grinder].forEach { store.context.insert($0) }
        store.context.insert(tool)
        store.context.insert(bean)
        for (dose, time) in [(15.0, 100.0), (16.0, 300.0), (17.0, 200.0)] {
            let recipe = Recipe(updatedAt: Date(timeIntervalSince1970: time))
            store.context.insert(recipe)
            recipe.dose = dose
            recipe.bean = bean
            recipe.grinder = grinder
            recipe.tool = tool
        }
        try store.context.save()
        #expect(bean.recipe(grinder: grinder, tool: tool)?.dose == 16)
        #expect(bean.recipe(grinder: nil, tool: tool) == nil)
        #expect(bean.hasRecipe(for: .drip))
        #expect(!bean.hasRecipe(for: .espresso))

        // A deleted dripper hides its recipes.
        store.context.delete(tool)
        try store.context.save()
        #expect(!bean.hasRecipe(for: .drip))
    }

    @Test func roasteryListsBeansByName() throws {
        let store = try TestStore()
        for name in ["Kenya", "Colombia", "Ethiopia"] {
            #expect(store.model.addBean(name: name, colorName: "Grass", roastDate: nil, roasteryName: "Sey"))
        }
        let sey = try #require(store.model.roastery(named: "Sey"))
        #expect(sey.sortedBeans.map(\.name) == ["Colombia", "Ethiopia", "Kenya"])
    }
}

// MARK: - Backups, edge cases

@MainActor
@Suite(.serialized) struct BackupEdgeCaseTests {

    private func sampleBackup() throws -> BackupFile {
        let store = try TestStore()
        try store.addSampleData()
        let url = try #require(store.model.makeBackupFile())
        return try store.model.readBackup(at: url)
    }

    @Test func fileNameHasTheDate() throws {
        let date = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 4, hour: 12)))
        #expect(BackupService.suggestedFileName(for: date) == "Coffee Recipe Backup 2026-12-04.json")

        let store = try TestStore()
        let url = try #require(store.model.makeBackupFile())
        #expect(url.lastPathComponent.hasPrefix("Coffee Recipe Backup "))
        #expect(url.pathExtension == "json")
    }

    @Test func tooLargeFilesAreRefusedBeforeReading() throws {
        let store = try TestStore()
        let url = FileManager.default.temporaryDirectory.appending(path: "huge-\(UUID().uuidString).json")
        #expect(FileManager.default.createFile(atPath: url.path(percentEncoded: false), contents: nil))
        let handle = try FileHandle(forWritingTo: url)
        try handle.truncate(atOffset: UInt64(BackupService.maximumFileSize + 1))
        try handle.close()
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(throws: BackupError.notABackup) { try store.model.readBackup(at: url) }
    }

    @Test func summaryAndConfirmation() throws {
        let backup = try sampleBackup()
        #expect(backup.summary == "2 roasteries, 2 beans, 2 recipes")
        #expect(backup.hasRecipes)
        #expect(BackupService.confirmationMessage(for: backup, cloudSyncEnabled: false)
                == "This backup has 2 roasteries, 2 beans, 2 recipes. It will replace everything in Coffee Recipe on this device. This can't be undone.")
        #expect(BackupService.confirmationMessage(for: backup, cloudSyncEnabled: true).contains("other devices signed in to iCloud"))
    }

    @Test func restoresTheModeAndCurrentItems() throws {
        let source = try TestStore()
        try source.addSampleData()
        source.model.currentMode = .drip
        let backup = try BackupService.decode(try BackupService.encode(try BackupService.makeBackup(
            from: source.context, settings: .init(currentMode: "drip", selections: [
                .init(mode: "drip", kind: "grinder", id: try #require(source.model.selectedID(.grinder, mode: .drip)))
            ]))))
        let target = try TestStore()
        target.model.currentMode = .espresso
        #expect(target.model.restore(backup))
        #expect(target.model.currentMode == .drip)
        #expect(target.model.selectedID(.grinder, mode: .drip) == source.model.selectedID(.grinder, mode: .drip))
        #expect(target.model.selectedID(.tool, mode: .espresso) == nil)
    }

    /// Every kind of damage is caught before anything is replaced.
    @Test func validationCatchesEachProblem() throws {
        let good = try sampleBackup()
        try BackupService.validate(good)

        var damaged: [(String, BackupFile)] = []
        func variant(_ name: String, _ change: (inout BackupFile) -> Void) {
            var copy = good
            change(&copy)
            damaged.append((name, copy))
        }
        let onyx = good.roasteries.firstIndex { $0.name == "Onyx" }!
        variant("unknown current mode") { $0.settings.currentMode = "tea" }
        variant("unknown grinder mode") { $0.grinders[0].mode = "tea" }
        variant("blank grinder name") { $0.grinders[0].name = "  " }
        variant("long tool name") { $0.tools[0].name = String(repeating: "x", count: 101) }
        variant("unknown roastery mode") { $0.roasteries[0].mode = "tea" }
        variant("unknown color") { $0.roasteries[0].beans[0].color = "Plaid" }
        variant("repeated id") { $0.tools[0].id = $0.grinders[0].id }
        variant("missing tool") { $0.roasteries[0].beans[0].recipes[0].toolID = UUID() }
        variant("negative dose") { $0.roasteries[0].beans[0].recipes[0].dose = -1 }
        variant("huge dose") { $0.roasteries[0].beans[0].recipes[0].dose = 10_000 }
        variant("not a number") { $0.roasteries[0].beans[0].recipes[0].dose = .nan }
        variant("too hot") { $0.roasteries[onyx].beans[0].recipes[0].waterTemperatureCelsius = 111 }
        variant("long notes") { $0.roasteries[0].beans[0].recipes[0].notes = String(repeating: "x", count: 5_001) }
        variant("long grind") { $0.roasteries[0].beans[0].recipes[0].grindLow = String(repeating: "1", count: 21) }
        variant("pour position") { $0.roasteries[onyx].beans[0].recipes[0].pours[0].position = 101 }
        variant("pour grams") { $0.roasteries[onyx].beans[0].recipes[0].pours[0].grams = 10_000 }
        variant("unknown setting") { $0.settings.selections = [.init(mode: "drip", kind: "kettle", id: UUID())] }
        variant("bean without roastery, bad color") {
            $0.beansWithoutRoastery = [.init(id: UUID(), createdAt: Date(), name: "Kenya", color: "Plaid", recipes: [])]
        }

        for (name, backup) in damaged {
            #expect(throws: BackupError.self, "\(name) wasn't caught") { try BackupService.validate(backup) }
        }
    }

    @Test func refusesTheWrongFormatAndVersion() {
        let wrongFormat = #"{"format": "something-else", "version": 1}"#
        #expect(throws: BackupError.notABackup) { try BackupService.decode(Data(wrongFormat.utf8)) }
        let versionZero = #"{"format": "coffee-recipe-backup", "version": 0}"#
        #expect(throws: BackupError.notABackup) { try BackupService.decode(Data(versionZero.utf8)) }
        let noVersion = #"{"format": "coffee-recipe-backup"}"#
        #expect(throws: BackupError.notABackup) { try BackupService.decode(Data(noVersion.utf8)) }
    }

    @Test func errorMessagesSayWhatHappened() {
        #expect(BackupError.notABackup.errorDescription == "This file isn't a Coffee Recipe backup.")
        #expect(BackupError.newerVersion.errorDescription?.contains("newer version") == true)
        #expect(BackupError.damaged("x").errorDescription?.hasSuffix("(x)") == true)
    }
}

// MARK: - Merging sync duplicates, edge cases

@MainActor
@Suite struct DuplicateMergeEdgeCaseTests {

    @Test func toolsWithTheSameNameInDifferentModesStayApart() throws {
        let store = try TestStore()
        store.context.insert(Tool(name: "Cafelat", mode: .espresso))
        store.context.insert(Tool(name: "Cafelat", mode: .drip))
        try store.context.save()
        #expect(try DuplicateMerger.merge(in: store.context) == false)
        #expect(try store.count(Tool.self) == 2)
    }

    @Test func grinderNamesKeepTheirCaseButRoasteriesDont() throws {
        let store = try TestStore()
        store.context.insert(Grinder(name: "DF64", mode: .espresso))
        store.context.insert(Grinder(name: "df64", mode: .espresso))
        store.context.insert(Roastery(name: "Onyx", createdAt: Date(timeIntervalSince1970: 100)))
        store.context.insert(Roastery(name: " onyx ", createdAt: Date(timeIntervalSince1970: 200)))
        try store.context.save()
        #expect(try DuplicateMerger.merge(in: store.context))
        #expect(try store.count(Grinder.self) == 2)
        #expect(try store.all(Roastery.self).map(\.name) == ["Onyx"])
    }

    @Test func recipesMissingEquipmentArentMerged() throws {
        let store = try TestStore()
        let bean = Bean(name: "Kenya", colorName: "Grass")
        store.context.insert(bean)
        for _ in 0..<2 {
            let recipe = Recipe()
            store.context.insert(recipe)
            recipe.bean = bean
        }
        try store.context.save()
        #expect(try DuplicateMerger.merge(in: store.context) == false)
        #expect(try store.count(Recipe.self) == 2)
    }

    @Test func aMergedBeanKeepsThePinAndRoastDate() throws {
        let store = try TestStore()
        let keeper = Bean(name: "Kenya", colorName: "Grass", createdAt: Date(timeIntervalSince1970: 100))
        let extra = Bean(name: "Kenya ", colorName: "Lemon", roastDate: Date(timeIntervalSince1970: 50), createdAt: Date(timeIntervalSince1970: 200))
        extra.pinnedAt = Date(timeIntervalSince1970: 300)
        store.context.insert(keeper)
        store.context.insert(extra)
        try store.context.save()
        #expect(try DuplicateMerger.merge(in: store.context))
        let beans = try store.all(Bean.self)
        #expect(beans.map(\.uuid) == [keeper.uuid])
        #expect(keeper.roastDate == Date(timeIntervalSince1970: 50))
        #expect(keeper.pinnedAt == Date(timeIntervalSince1970: 300))
        #expect(keeper.colorName == "Grass")
    }

    @Test func duplicateStepsOfAMergedAwayRecipeGoWithIt() throws {
        let store = try TestStore()
        let grinder = Grinder(name: "C40", mode: .drip)
        let tool = Tool(name: "V60", mode: .drip)
        let bean = Bean(name: "Kenya", colorName: "Grass")
        store.context.insert(grinder)
        store.context.insert(tool)
        store.context.insert(bean)
        for time in [100.0, 200.0] {
            let recipe = Recipe(updatedAt: Date(timeIntervalSince1970: time))
            store.context.insert(recipe)
            recipe.bean = bean
            recipe.grinder = grinder
            recipe.tool = tool
            for position in [0, 0, 1] {
                let step = PourStep(position: position, grams: time, seconds: 10)
                store.context.insert(step)
                step.recipe = recipe
            }
        }
        try store.context.save()
        #expect(try DuplicateMerger.merge(in: store.context))
        let recipes = try store.all(Recipe.self)
        #expect(recipes.count == 1)
        #expect(try store.count(PourStep.self) == 2)
        #expect(recipes.first?.sortedPours.allSatisfy { $0.grams == 200 } == true)
    }
}
