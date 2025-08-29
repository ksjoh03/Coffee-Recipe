//
//  EditGrinderView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/26/25.
//

import SwiftUI

struct EditGrinderView: View {
    
    @Environment(CoffeeModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) var colorScheme
    
    var grinder: String
    var isEditMode: Bool
    
    @State private var grinderName: String = ""
    @State private var showWarning = false
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(isEditMode ? "Edit Grinder" : "Add Grinder")
                .font(.bigHeading)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
            HStack {
                TextField("Grinder name", text: $grinderName)
                    .font(.mainText)
                    .padding(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color("Gray Text Box"))
                    )
                    .onChange(of: grinderName) { oldValue, newValue in
                        grinderName = TextHelper.limitChars(grinderName, limit: 60)
                    }
                
                Button(isEditMode ? "Save" : "Add") {
                    if grinder == grinderName {
                        dismiss()
                    }
                    else if model.duplicateGrinder(grinderName) {
                        showWarning = true
                    }
                    else {
                        if isEditMode {
                            model.editGrinder(oldGrinder: grinder, newGrinder: grinderName)
                        }
                        else {
                            model.addGrinder(grinderName)
                        }
                        dismiss()
                    }
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 20))
                .disabled(grinderName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            
            if self.showWarning {
                Text("You already have a grinder with this name. Please choose a different name.")
                    .font(.featuredText)
                    .foregroundStyle(.red)
            }
            
            Spacer()
        }
        .padding(.horizontal)
        .padding(.top)
        .onAppear {
            grinderName = grinder
        }
        
    }
}

#Preview {
    EditGrinderView(grinder: "DF64V", isEditMode: false)
}
