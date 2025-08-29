//
//  EditRoasteryView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/26/25.
//

import SwiftUI

struct EditRoasteryView: View {
    
    @Environment(CoffeeModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) var colorScheme
    
    var roastery: Roastery
    var isEditMode: Bool
    
    @State private var roasteryName: String = ""
    @State private var showWarning = false
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(isEditMode ? "Edit Roastery" : "Add Roastery")
                .font(.bigHeading)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
            HStack {
                TextField("Roastery name", text: $roasteryName)
                    .font(.mainText)
                    .padding(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color("Gray Text Box"))
                    )
                    .onChange(of: roasteryName) { oldValue, newValue in
                        roasteryName = TextHelper.limitChars(roasteryName, limit: 34)
                    }
                
                Button(isEditMode ? "Save" : "Add") {
                    if roastery.name == roasteryName {
                        dismiss()
                    }
                    else if model.duplicateRoastery(roasteryName) {
                        showWarning = true
                    }
                    else {
                        if isEditMode {
                            var newRoastery = Roastery(name: roasteryName)
                            newRoastery.beans = roastery.beans
                            
                            model.editRoastery(oldRoastery: roastery, newRoastery: newRoastery)
                        }
                        else {
                            model.addRoastery(roasteryName)
                        }
                        dismiss()
                    }
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 20))
                .disabled(roasteryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            
            if self.showWarning {
                Text("You already have a roastery with this name. Please choose a different name.")
                    .font(.featuredText)
                    .foregroundStyle(.red)
            }
            
            Spacer()
        }
        .padding(.horizontal)
        .padding(.top)
        .onAppear {
            roasteryName = roastery.name
        }
    }
}

#Preview {
    EditRoasteryView(roastery: Roastery(name: ""), isEditMode: false)
}
