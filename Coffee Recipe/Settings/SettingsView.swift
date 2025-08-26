//
//  SettingsView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/19/25.
//

import SwiftUI
import FirebaseAuth

struct SettingsView: View {
    
    @Environment(CoffeeModel.self) var model
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        @Bindable var model = model
        
        VStack(alignment: .leading, spacing: 0) {
            Text("Settings")
                .font(.screenHeading)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
                .padding(.bottom, 20)
            
            Divider()
                .padding(.bottom, 20)
            

            Text("Change extraction mode")
                .font(.smallHeading)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
                .padding(.bottom, 16)
            
            Picker("Extraction mode",
                   selection: $model.currentExtractionMode) {
                Text("Espresso")
                    .tag("espresso")
                Text("Drip")
                    .tag("drip")
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding(.bottom, 10)
            .onChange(of: model.currentExtractionMode) { oldValue, newValue in
                model.updateExtractionMode()
            }
            
            Divider()
                .padding(.bottom, 20)
            
            
            Button {
                // TODO
            } label: {
                HStack {
                    Text("Change or Edit grinder")
                        .font(.smallHeading)
                        .foregroundStyle(colorScheme == .dark ? .white : .black)
                    Spacer()
                    Image("Drill-in")
                }
                .padding(.bottom, 20)
            }
            
            Divider()
                .padding(.bottom, 20)
            
            
            Button {
                // TODO
            } label: {
                HStack {
                    Text("Change or Edit extraction tool")
                        .font(.smallHeading)
                        .foregroundStyle(colorScheme == .dark ? .white : .black)
                    Spacer()
                    Image("Drill-in")
                }
                .padding(.bottom, 20)
            }
            
            Divider()
                .padding(.bottom, 20)
            
            
            Button {
                // TODO
            } label: {
                HStack {
                    Text("Change or Edit extraction tool")
                        .font(.smallHeading)
                        .foregroundStyle(colorScheme == .dark ? .white : .black)
                    Spacer()
                    Image("Drill-in")
                }
                .padding(.bottom, 20)
            }
            
            Divider()
                .padding(.bottom, 20)
            
            
            Button {
                // TODO
            } label: {
                HStack {
                    Text("Account Settings")
                        .font(.smallHeading)
                        .foregroundStyle(colorScheme == .dark ? .white : .black)
                    Spacer()
                    Image("Drill-in")
                }
                .padding(.bottom, 20)
            }
            
            Divider()
                .padding(.bottom, 20)
            
            
            Text("Log Out")
                .foregroundStyle(.red)
                .onTapGesture {
                    try? Auth.auth().signOut()
                }
            
            Spacer()
        }
        .padding(30)
    }
}

#Preview {
    SettingsView()
}
