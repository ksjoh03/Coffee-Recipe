//
//  MockData.swift
//  Coffee Recipe
//
//  Debug builds only. Launch with the "-mockData" argument to open a separate local store
//  filled with a realistic set of beans and recipes, for trying the app by hand.
//  Your real data and iCloud are never touched. Add "-mockDataReset" to start it over.
//

#if DEBUG
import Foundation
import SwiftData

@MainActor
enum MockData {

    static var isEnabled: Bool {
        ProcessInfo.processInfo.arguments.contains("-mockData")
    }

    /// The store file, emptied first when launched with "-mockDataReset".
    static func storeURL() -> URL {
        let url = URL.applicationSupportDirectory.appending(path: "MockData.store")
        if ProcessInfo.processInfo.arguments.contains("-mockDataReset") {
            let path = url.path(percentEncoded: false)
            for suffix in ["", "-shm", "-wal"] {
                try? FileManager.default.removeItem(atPath: path + suffix)
            }
            if let defaults = UserDefaults(suiteName: "MockData") {
                for key in defaults.dictionaryRepresentation().keys {
                    defaults.removeObject(forKey: key)
                }
            }
        }
        return url
    }

    private struct Espresso {
        var dose: Double, grind: String, yield: Double, seconds: Int?, notes: String
        var grindHigh: String? = nil
    }

    private struct Drip {
        var dose: Double, grind: String, temperature: Double?, pours: [(grams: Double, seconds: Int)], notes: String
    }

    private struct BeanSeed {
        var name: String
        var roastery: String?
        var color: String
        var roastedDaysAgo: Int?
        var addedDaysAgo: Int
        var pinned = false
        var espresso: Espresso? = nil
        var drip: Drip? = nil
        /// Use the second machine or dripper instead of the first.
        var altTool = false
    }

    /// 8 beans from 6 roasteries (one bean has none), with espresso and drip recipes.
    static func seedIfEmpty(_ model: CoffeeModel) {
        guard model.isEmpty else { return }
        let context = model.context
        let calendar = Calendar.current
        func daysAgo(_ days: Int) -> Date { calendar.date(byAdding: .day, value: -days, to: Date()) ?? Date() }

        // Grinders are shared by both modes.
        let df64 = Grinder(name: "DF64", mode: .espresso, createdAt: daysAgo(90))
        let c40 = Grinder(name: "Comandante C40", mode: .drip, createdAt: daysAgo(80))
        let lineaMini = Tool(name: "Linea Mini", mode: .espresso, createdAt: daysAgo(90))
        let gaggia = Tool(name: "Gaggia Classic", mode: .espresso, createdAt: daysAgo(60))
        let v60 = Tool(name: "Hario V60", mode: .drip, createdAt: daysAgo(80))
        let kalita = Tool(name: "Kalita Wave", mode: .drip, createdAt: daysAgo(40))
        let origami = Tool(name: "Origami", mode: .drip, createdAt: daysAgo(20))
        [df64, c40].forEach { context.insert($0) }
        [lineaMini, gaggia, v60, kalita, origami].forEach { context.insert($0) }

        let fourSix: [(grams: Double, seconds: Int)] = [(50, 45), (70, 45), (60, 45), (60, 45), (60, 45)]
        let simple: [(grams: Double, seconds: Int)] = [(45, 40), (105, 30), (100, 30)]

        let seeds: [BeanSeed] = [
            BeanSeed(name: "Hair Bender", roastery: "Stumptown", color: "Dark Red", roastedDaysAgo: 9, addedDaysAgo: 30, pinned: true,
                     espresso: Espresso(dose: 18, grind: "12", yield: 38, seconds: 28, notes: "Chocolatey. Grind finer if it tastes sour."),
                     drip: Drip(dose: 15, grind: "24", temperature: 94, pours: simple, notes: "")),
            BeanSeed(name: "Geometry", roastery: "Onyx Coffee Lab", color: "Grape", roastedDaysAgo: 5, addedDaysAgo: 2,
                     espresso: Espresso(dose: 18.5, grind: "11", yield: 42, seconds: 30, notes: "Berry and lemon. Try a longer ratio.")),
            BeanSeed(name: "Southern Weather", roastery: "Onyx Coffee Lab", color: "Tangerine", roastedDaysAgo: 14, addedDaysAgo: 12,
                     drip: Drip(dose: 20, grind: "26", temperature: 93, pours: fourSix, notes: "4:6 method. Sweet and round.")),
            BeanSeed(name: "Holler Mountain", roastery: "Stumptown", color: "Lemon", roastedDaysAgo: 21, addedDaysAgo: 25,
                     // Saved before the grind level became one value, to show how old ranges look.
                     espresso: Espresso(dose: 18, grind: "13", yield: 36, seconds: 27, notes: "Saved with an old grind range.", grindHigh: "15")),
            BeanSeed(name: "Hologram", roastery: "Counter Culture", color: "Deep Blue", roastedDaysAgo: 3, addedDaysAgo: 1,
                     espresso: Espresso(dose: 19, grind: "12.5", yield: 40, seconds: 29, notes: ""),
                     altTool: true),
            BeanSeed(name: "Kenya Karogoto", roastery: "Sey", color: "Grass", roastedDaysAgo: 18, addedDaysAgo: 8,
                     drip: Drip(dose: 15, grind: "27", temperature: 96, pours: [(50, 45), (100, 40), (100, 40)], notes: "Very juicy. Pour slowly."),
                     altTool: true),
            BeanSeed(name: "Ethiopia Shantawene", roastery: "Black & White", color: "Hot Pink", roastedDaysAgo: nil, addedDaysAgo: 4),
            BeanSeed(name: "Neighbor's Gift", roastery: nil, color: "Dark Mint", roastedDaysAgo: 30, addedDaysAgo: 40,
                     drip: Drip(dose: 16, grind: "25", temperature: nil, pours: simple, notes: "No label, tastes like a medium roast.")),
        ]

        var roasteries: [String: Roastery] = [:]
        for seed in seeds {
            let bean = Bean(
                name: seed.name,
                colorName: seed.color,
                roastDate: seed.roastedDaysAgo.map(daysAgo),
                createdAt: daysAgo(seed.addedDaysAgo)
            )
            context.insert(bean)
            if seed.pinned {
                bean.pinnedAt = daysAgo(1)
            }
            if let name = seed.roastery {
                let roastery = roasteries[name] ?? {
                    let new = Roastery(name: name, createdAt: daysAgo(60))
                    context.insert(new)
                    roasteries[name] = new
                    return new
                }()
                bean.roastery = roastery
            }

            if let espresso = seed.espresso {
                let recipe = Recipe(createdAt: bean.createdAt, updatedAt: bean.createdAt)
                context.insert(recipe)
                recipe.bean = bean
                recipe.grinder = df64
                recipe.tool = seed.altTool ? gaggia : lineaMini
                recipe.dose = espresso.dose
                recipe.grindLow = espresso.grind
                recipe.grindHigh = espresso.grindHigh ?? espresso.grind
                recipe.yieldGrams = espresso.yield
                recipe.targetShotSeconds = espresso.seconds
                recipe.notes = espresso.notes
            }

            if let drip = seed.drip {
                let recipe = Recipe(createdAt: bean.createdAt, updatedAt: bean.createdAt)
                context.insert(recipe)
                recipe.bean = bean
                recipe.grinder = c40
                recipe.tool = seed.altTool ? kalita : v60
                recipe.dose = drip.dose
                recipe.grindLow = drip.grind
                recipe.grindHigh = drip.grind
                recipe.waterTemperatureCelsius = drip.temperature
                recipe.notes = drip.notes
                for (position, pour) in drip.pours.enumerated() {
                    let step = PourStep(position: position, grams: pour.grams, seconds: pour.seconds)
                    context.insert(step)
                    step.recipe = recipe
                }
            }
        }

        do {
            try context.save()
            model.select(.grinder, df64.uuid, mode: .espresso)
            model.select(.tool, lineaMini.uuid, mode: .espresso)
            model.select(.grinder, c40.uuid, mode: .drip)
            model.select(.tool, v60.uuid, mode: .drip)
        } catch {
            print("[MockData] Creating sample data failed: \(error.localizedDescription)")
        }
    }
}
#endif
