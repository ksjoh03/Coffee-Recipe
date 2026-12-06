//
//  CoffeeRecipe.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/18/25.
//

import SwiftUI
import SwiftData

@main
struct CoffeeRecipe: App {

    private let launch = Persistence.launch()

    init() {
        AppTips.configure()
    }

    var body: some Scene {
        WindowGroup {
            switch launch {
            case .ready(let container, let model):
                ScreenView()
                    .environment(model)
                    .modelContainer(container)
            case .failed(let message):
                StartupErrorView(message: message)
            }
        }
    }
}

/// Shown when the saved data can't be opened. The data file is left untouched.
struct StartupErrorView: View {
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Your data couldn't be opened")
                .font(.screenHeading)
            Text("Coffee Recipe hasn't changed or erased anything. Try closing and reopening the app, or check for an update.")
                .font(.mainText)
            Text(message)
                .font(.featuredText)
                .foregroundStyle(Color.hintGray)
            Spacer()
        }
        .padding(30)
    }
}
