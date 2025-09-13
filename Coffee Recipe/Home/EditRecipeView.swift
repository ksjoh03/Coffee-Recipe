//
//  EditRecipeView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/27/25.
//

import SwiftUI

struct EditRecipeView: View {
    
    @Environment(CoffeeModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) var colorScheme
    
    var recipe: Recipe
    var isEditMode: Bool
    @Binding var display: Bool
    
    @State private var amount: String = ""
    @State private var grindLevelLow: String = ""
    @State private var grindLevelHigh: String = ""
    @State private var extraction: String = ""
    @State private var bloom: String = ""
    @State private var bloomTime: String = ""
    @State private var firstPour: String = ""
    @State private var firstPourTime: String = ""
    @State private var secondPour: String = ""
    @State private var secondPourTime: String = ""
    @State private var thirdPour: String = ""
    @State private var thirdPourTime: String = ""
    @State private var fourthPour: String = ""
    @State private var fourthPourTime: String = ""
    @State private var fifthPour: String = ""
    @State private var fifthPourTime: String = ""
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Text(isEditMode ? "Edit Recipe" : "Add Recipe")
                    .font(.bigHeading)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                    .padding(.bottom, 30)
                
                Text("Beans:")
                    .font(.smallHeading)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                    .padding(.bottom, 5)
                
                HStack {
                    TextField("", text: $amount)
                        .keyboardType(.decimalPad)
                        .font(.mainText)
                        .padding(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(Color("Gray Text Box"))
                        )
                        .frame(width: 60)
                        .onChange(of: amount) { oldValue, newValue in
                            amount = TextHelper.limitChars(amount, limit: 4)
                        }
                    
                    Text("g")
                        .font(.mainText)
                    
                    Spacer()
                }
                .padding(.bottom, 20)
                
                Text("Grind Level:")
                    .font(.smallHeading)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                    .padding(.bottom, 5)
                
                HStack {
                    TextField("", text: $grindLevelLow)
                        .keyboardType(.numberPad)
                        .font(.mainText)
                        .padding(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(Color("Gray Text Box"))
                        )
                        .frame(width: 60)
                        .onChange(of: grindLevelLow) { oldValue, newValue in
                            grindLevelLow = TextHelper.limitChars(grindLevelLow, limit: 3)
                        }
                    Text(" - ")
                        .font(.mainText)
                    TextField("", text: $grindLevelHigh)
                        .keyboardType(.numberPad)
                        .font(.mainText)
                        .padding(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(Color("Gray Text Box"))
                        )
                        .frame(width: 60)
                        .onChange(of: grindLevelHigh) { oldValue, newValue in
                            grindLevelHigh = TextHelper.limitChars(grindLevelHigh, limit: 3)
                        }
                }
                .padding(.bottom, 20)
                
                if model.currentExtractionMode == "espresso" {
                    Text("Extraction:")
                        .font(.smallHeading)
                        .foregroundStyle(colorScheme == .dark ? .white : .black)
                        .padding(.bottom, 5)
                    
                    HStack {
                        TextField("", text: $extraction)
                            .keyboardType(.numberPad)
                            .font(.mainText)
                            .padding(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(Color("Gray Text Box"))
                            )
                            .frame(width: 60)
                            .onChange(of: extraction) { oldValue, newValue in
                                extraction = TextHelper.limitChars(extraction, limit: 3)
                            }
                        
                        Text("g")
                            .font(.mainText)
                    }
                    .padding(.bottom, 20)
                }
                
                else if model.currentExtractionMode == "drip" {
                    HStack {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Bloom:")
                                .font(.smallHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 5)
                            
                            HStack {
                                TextField("", text: $bloom)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: bloom) { oldValue, newValue in
                                        bloom = TextHelper.limitChars(bloom, limit: 4)
                                    }
                                Text("g")
                                    .font(.mainText)
                            }
                        }
                        .padding(.trailing, 40)
                        
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Time:")
                                .font(.smallHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 5)
                            
                            HStack {
                                TextField("", text: $bloomTime)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: bloomTime) { oldValue, newValue in
                                        bloomTime = TextHelper.limitChars(bloomTime, limit: 3)
                                    }
                                
                                Text("s")
                                    .font(.mainText)
                            }
                        }
                    }
                    .padding(.bottom, 10)
                    
                    HStack {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("1st Pour:")
                                .font(.smallHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 5)
                            
                            HStack {
                                TextField("", text: $firstPour)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: firstPour) { oldValue, newValue in
                                        firstPour = TextHelper.limitChars(firstPour, limit: 4)
                                    }
                                Text("g")
                                    .font(.mainText)
                            }
                        }
                        .padding(.trailing, 40)
                        
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Time:")
                                .font(.smallHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 5)
                            
                            HStack {
                                TextField("", text: $firstPourTime)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: firstPourTime) { oldValue, newValue in
                                        firstPourTime = TextHelper.limitChars(firstPourTime, limit: 3)
                                    }
                                
                                Text("s")
                                    .font(.mainText)
                            }
                        }
                    }
                    .padding(.bottom, 10)
                    
                    HStack {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("2nd Pour:")
                                .font(.smallHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 5)
                            
                            HStack {
                                TextField("", text: $secondPour)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: secondPour) { oldValue, newValue in
                                        secondPour = TextHelper.limitChars(secondPour, limit: 4)
                                    }
                                Text("g")
                                    .font(.mainText)
                            }
                        }
                        .padding(.trailing, 40)
                        
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Time:")
                                .font(.smallHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 5)
                            
                            HStack {
                                TextField("", text: $secondPourTime)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: secondPourTime) { oldValue, newValue in
                                        secondPourTime = TextHelper.limitChars(secondPourTime, limit: 3)
                                    }
                                Text("s")
                                    .font(.mainText)
                            }
                        }
                    }
                    .padding(.bottom, 10)
                    
                    HStack {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("3rd Pour:")
                                .font(.smallHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 5)
                            
                            HStack {
                                TextField("", text: $thirdPour)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: thirdPour) { oldValue, newValue in
                                        thirdPour = TextHelper.limitChars(thirdPour, limit: 4)
                                    }
                                Text("g")
                                    .font(.mainText)
                            }
                        }
                        .padding(.trailing, 40)
                        
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Time:")
                                .font(.smallHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 5)
                            
                            HStack {
                                TextField("", text: $thirdPourTime)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: thirdPourTime) { oldValue, newValue in
                                        thirdPourTime = TextHelper.limitChars(thirdPourTime, limit: 3)
                                    }
                                Text("s")
                                    .font(.mainText)
                            }
                        }
                    }
                    .padding(.bottom, 10)
                    
                    HStack {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("4th Pour:")
                                .font(.smallHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 5)
                            
                            HStack {
                                TextField("", text: $fourthPour)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: fourthPour) { oldValue, newValue in
                                        fourthPour = TextHelper.limitChars(fourthPour, limit: 4)
                                    }
                                Text("g")
                                    .font(.mainText)
                            }
                        }
                        .padding(.trailing, 40)
                        
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Time:")
                                .font(.smallHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 5)
                            
                            HStack {
                                TextField("", text: $fourthPourTime)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: fourthPourTime) { oldValue, newValue in
                                        fourthPourTime = TextHelper.limitChars(fourthPourTime, limit: 3)
                                    }
                                Text("s")
                                    .font(.mainText)
                            }
                        }
                    }
                    .padding(.bottom, 10)
                    
                    HStack {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("5th Pour:")
                                .font(.smallHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 5)
                            
                            HStack {
                                TextField("", text: $fifthPour)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: fifthPour) { oldValue, newValue in
                                        fifthPour = TextHelper.limitChars(fifthPour, limit: 4)
                                    }
                                Text("g")
                                    .font(.mainText)
                            }
                        }
                        .padding(.trailing, 40)
                        
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Time:")
                                .font(.smallHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 5)
                            
                            HStack {
                                TextField("", text: $fifthPourTime)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: fifthPourTime) { oldValue, newValue in
                                        fifthPourTime = TextHelper.limitChars(fifthPourTime, limit: 3)
                                    }
                                Text("s")
                                    .font(.mainText)
                            }
                        }
                    }
                    .padding(.bottom, 20)
                }
                
                Button(isEditMode ? "Save" : "Add") {
                    let newRecipe = Recipe(grinder: model.data.currentGrinder!, tool: model.data.currentTool!, amount: amount, grindLevelLow: grindLevelLow, grindLevelHigh: grindLevelHigh, extraction: extraction, bloom: bloom, bloomTime: bloomTime, firstPour: firstPour, firstPourTime: firstPourTime, secondPour: secondPour, secondPourTime: secondPourTime, thirdPour: thirdPour, thirdPourTime: thirdPourTime, fourthPour: fourthPour, fourthPourTime: fourthPourTime, fifthPour: fifthPour, fifthPourTime: fifthPourTime)
                    
                    if isEditMode {
                        model.editRecipe(oldRecipe: recipe, newRecipe: newRecipe, bean: model.selectedBean!.name)
                    }
                    else {
                        model.addRecipe(newRecipe, bean: model.selectedBean!.name)
                    }
                    display = true
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 20))
                .disabled(shouldDisable())
            }
            .padding(.horizontal, 30)
            .padding(.top, 30)
            .onAppear {
                amount = recipe.amount
                grindLevelLow = recipe.grindLevelLow
                grindLevelHigh = recipe.grindLevelHigh
                if recipe.extraction != nil {
                    extraction = recipe.extraction!
                }
                if recipe.bloom != nil {
                    bloom = recipe.bloom!
                }
                if recipe.bloomTime != nil {
                    bloomTime = recipe.bloomTime!
                }
                if recipe.firstPour != nil {
                    firstPour = recipe.firstPour!
                }
                if recipe.firstPourTime != nil {
                    firstPourTime = recipe.firstPourTime!
                }
                if recipe.secondPour != nil {
                    secondPour = recipe.secondPour!
                }
                if recipe.secondPourTime != nil {
                    secondPourTime = recipe.secondPourTime!
                }
                if recipe.thirdPour != nil {
                    thirdPour = recipe.thirdPour!
                }
                if recipe.thirdPourTime != nil {
                    thirdPourTime = recipe.thirdPourTime!
                }
                if recipe.fourthPour != nil {
                    fourthPour = recipe.fourthPour!
                }
                if recipe.fourthPourTime != nil {
                    fourthPourTime = recipe.fourthPourTime!
                }
                if recipe.fifthPour != nil {
                    fifthPour = recipe.fifthPour!
                }
                if recipe.fifthPourTime != nil {
                    fifthPourTime = recipe.fifthPourTime!
                }
            }
        }
        
    }
    
    private func shouldDisable() -> Bool {
        if model.currentExtractionMode == "espresso" {
            return amount.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || grindLevelLow.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || grindLevelHigh.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || extraction.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        else {
            var groupFilled = true
            
            if !bloom.isEmpty {
                if bloomTime.isEmpty {
                    groupFilled = false
                }
            }
            if !firstPour.isEmpty {
                if firstPourTime.isEmpty {
                    groupFilled = false
                }
            }
            if !secondPour.isEmpty {
                if secondPourTime.isEmpty {
                    groupFilled = false
                }
            }
            if !thirdPour.isEmpty {
                if thirdPourTime.isEmpty {
                    groupFilled = false
                }
            }
            if !fourthPour.isEmpty {
                if fourthPourTime.isEmpty {
                    groupFilled = false
                }
            }
            if !fifthPour.isEmpty {
                if fifthPourTime.isEmpty {
                    groupFilled = false
                }
            }
            
            return amount.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || grindLevelLow.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || grindLevelHigh.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !groupFilled
        }
    }
}
