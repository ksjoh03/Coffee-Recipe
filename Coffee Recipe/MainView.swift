//
//  MainView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/19/25.
//

import SwiftUI

struct MainView: View {

    private enum Tab: Hashable {
        case home, settings
    }

    @State private var selectedTab: Tab = .home

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Image(systemName: "house")
                    Text("Home")
                }
                .tag(Tab.home)

            SettingsView()
                .tabItem {
                    Image(systemName: "gear")
                    Text("Settings")
                }
                .tag(Tab.settings)
        }
        .saveErrorAlert()
        #if DEBUG
        .onChange(of: selectedTab) { _, tab in
            if tab == .home { SpeedLog.start("Open Home tab") }
        }
        #endif
    }
}

#if DEBUG
#Preview {
    MainView()
        .previewEnvironment()
}
#endif
