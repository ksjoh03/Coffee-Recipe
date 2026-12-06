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

