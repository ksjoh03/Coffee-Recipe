//
//  SettingsView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/19/25.
//

import SwiftUI
import FirebaseAuth

struct SettingsView: View {
    
    @Environment(CoffeeModel.self) private var model
    @Environment(\.colorScheme) private var colorScheme
    
    @State var showGrinder = false
    @State var showTool = false
    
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
            .frame(width: 200)
            .padding(.bottom, 10)
            .onChange(of: model.currentExtractionMode) { oldValue, newValue in
                model.updateExtractionMode()
            }
            
            Divider()
                .padding(.bottom, 20)
            
            
            Button {
                showGrinder = true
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
                showTool = true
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
        .sheet(isPresented: $showGrinder, content: {
            GrinderView()
        })
        .sheet(isPresented: $showTool, content: {
            ToolView()
        })
        .padding(30)
    }
}

#Preview {
    SettingsView()
}
