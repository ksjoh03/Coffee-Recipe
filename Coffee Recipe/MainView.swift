//
//  ContentView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/18/25.
//

import SwiftUI
import FirebaseAuth

struct MainView: View {
    
    @Environment(CoffeeModel.self) var model
    
    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Image(systemName: "house")
                    Text("Home")
                }
            
            SettingsView()
                .tabItem {
                    Image(systemName: "gear")
                    Text("Settings")
                }
        }
        .task {
            model.getData()
        }
    }
    
}

#Preview {
    MainView()
}
