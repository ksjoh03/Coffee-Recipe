//
//  PreviewSupport.swift
//  Coffee Recipe
//
//  Sample data for Xcode previews. Debug builds only.
//

#if DEBUG
import SwiftUI
import SwiftData

@MainActor
enum PreviewData {

    static let container: ModelContainer = {
        let schema = Schema(CoffeeSchema.models)
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let container = try! ModelContainer(for: schema, configurations: configuration)
        let context = container.mainContext

        let grinder = Grinder(name: "DF64", mode: .espresso)
        let tool = Tool(name: "Linea Mini", mode: .espresso)
        let roastery = Roastery(name: "Stumptown", mode: .espresso)
        context.insert(grinder)
        context.insert(tool)
        context.insert(roastery)

        let bean = Bean(name: "Hair Bender", colorName: "Dark Red", roastDate: Calendar.current.date(byAdding: .day, value: -12, to: Date()))
        context.insert(bean)
        bean.roastery = roastery

        let recipe = Recipe()
        context.insert(recipe)
        recipe.dose = 18
        recipe.grindLow = "12"
        recipe.grindHigh = "14"
        recipe.yieldGrams = 36
        recipe.targetShotSeconds = 28
        recipe.notes = "Grind finer if sour."
        recipe.bean = bean
        recipe.grinder = grinder
        recipe.tool = tool
        return container
    }()

    static let model = CoffeeModel(
        context: container.mainContext,
        cloudSyncEnabled: false,
        defaults: UserDefaults(suiteName: "Previews") ?? .standard
    )
}

extension View {
    func previewEnvironment() -> some View {
        self
            .environment(PreviewData.model)
            .modelContainer(PreviewData.container)
    }
}
#endif
