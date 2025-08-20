//
//  SettingsView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/19/25.
//

import SwiftUI
import FirebaseAuth

struct SettingsView: View {
    var body: some View {
        List {
            Text("Log Out")
                .foregroundStyle(.red)
                .onTapGesture {
                    try? Auth.auth().signOut()
                }
        }
        .listStyle(.plain)
    }
}

#Preview {
    SettingsView()
}
