//
//  Coffee_RecipeApp.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/18/25.
//

import SwiftUI
import FirebaseCore


class AppDelegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
    FirebaseApp.configure()

    return true
  }
}

@main
struct CoffeeRecipe: App {
    
    @State var model = CoffeeModel()
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    var body: some Scene {
        WindowGroup {
            ScreenView()
                .environment(model)
        }
    }
}
