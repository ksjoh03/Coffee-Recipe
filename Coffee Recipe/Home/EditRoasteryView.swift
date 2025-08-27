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
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(isEditMode ? "Edit Roastery" : "Add Roastery")
                .font(.bigHeading)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
            HStack {
                TextField("Roastery name", text: $roasteryName)
                    .font(.featuredText)
                    .padding(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color("Gray Text Box"))
                    )
                    .onChange(of: roasteryName) { oldValue, newValue in
                        roasteryName = TextHelper.limitChars(roasteryName, limit: 34)
                    }
                
                Button(isEditMode ? "Save" : "Add") {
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
                .buttonStyle(.borderedProminent)
                .disabled(roasteryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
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
