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
    @State private var bloomTimeMin: String = ""
    @State private var bloomTimeSec: String = ""
    @State private var firstPour: String = ""
    @State private var firstPourTimeMin: String = ""
    @State private var firstPourTimeSec: String = ""
    @State private var secondPour: String = ""
    @State private var secondPourTimeMin: String = ""
    @State private var secondPourTimeSec: String = ""
    @State private var thirdPour: String = ""
    @State private var thirdPourTimeMin: String = ""
    @State private var thirdPourTimeSec: String = ""
    @State private var fourthPour: String = ""
    @State private var fourthPourTimeMin: String = ""
    @State private var fourthPourTimeSec: String = ""
    @State private var fifthPour: String = ""
    @State private var fifthPourTimeMin: String = ""
    @State private var fifthPourTimeSec: String = ""
    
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
                                TextField("", text: $bloomTimeMin)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: bloomTimeMin) { oldValue, newValue in
                                        bloomTimeMin = TextHelper.limitChars(bloomTimeMin, limit: 2)
                                    }
                                Text(" : ")
                                    .font(.mainText)
                                TextField("", text: $bloomTimeSec)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: bloomTimeSec) { oldValue, newValue in
                                        bloomTimeSec = TextHelper.limitChars(bloomTimeSec, limit: 2)
                                    }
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
                                TextField("", text: $firstPourTimeMin)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: firstPourTimeMin) { oldValue, newValue in
                                        firstPourTimeMin = TextHelper.limitChars(firstPourTimeMin, limit: 2)
                                    }
                                Text(" : ")
                                    .font(.mainText)
                                TextField("", text: $firstPourTimeSec)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: firstPourTimeSec) { oldValue, newValue in
                                        firstPourTimeSec = TextHelper.limitChars(firstPourTimeSec, limit: 2)
                                    }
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
                                TextField("", text: $secondPourTimeMin)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: secondPourTimeMin) { oldValue, newValue in
                                        secondPourTimeMin = TextHelper.limitChars(secondPourTimeMin, limit: 2)
                                    }
                                Text(" : ")
                                    .font(.mainText)
                                TextField("", text: $secondPourTimeSec)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: secondPourTimeSec) { oldValue, newValue in
                                        secondPourTimeSec = TextHelper.limitChars(secondPourTimeSec, limit: 2)
                                    }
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
                                TextField("", text: $thirdPourTimeMin)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: thirdPourTimeMin) { oldValue, newValue in
                                        thirdPourTimeMin = TextHelper.limitChars(thirdPourTimeMin, limit: 2)
                                    }
                                Text(" : ")
                                    .font(.mainText)
                                TextField("", text: $thirdPourTimeSec)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: thirdPourTimeSec) { oldValue, newValue in
                                        thirdPourTimeSec = TextHelper.limitChars(thirdPourTimeSec, limit: 2)
                                    }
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
                                TextField("", text: $fourthPourTimeMin)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: fourthPourTimeMin) { oldValue, newValue in
                                        fourthPourTimeMin = TextHelper.limitChars(fourthPourTimeMin, limit: 2)
                                    }
                                Text(" : ")
                                    .font(.mainText)
                                TextField("", text: $fourthPourTimeSec)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: fourthPourTimeSec) { oldValue, newValue in
                                        fourthPourTimeSec = TextHelper.limitChars(fourthPourTimeSec, limit: 2)
                                    }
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
                                TextField("", text: $fifthPourTimeMin)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: fifthPourTimeMin) { oldValue, newValue in
                                        fifthPourTimeMin = TextHelper.limitChars(fifthPourTimeMin, limit: 2)
                                    }
                                Text(" : ")
                                    .font(.mainText)
                                TextField("", text: $fifthPourTimeSec)
                                    .keyboardType(.numberPad)
                                    .font(.mainText)
                                    .padding(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color("Gray Text Box"))
                                    )
                                    .frame(width: 60)
                                    .onChange(of: fifthPourTimeSec) { oldValue, newValue in
                                        fifthPourTimeSec = TextHelper.limitChars(fifthPourTimeSec, limit: 2)
                                    }
                            }
                        }
                    }
                    .padding(.bottom, 20)
                }
                
                Button(isEditMode ? "Save" : "Add") {
                    let newRecipe = Recipe(grinder: model.data.currentGrinder!, tool: model.data.currentTool!, amount: amount, grindLevelLow: grindLevelLow, grindLevelHigh: grindLevelHigh, extraction: extraction, bloom: bloom, bloomTimeMin: bloomTimeMin, bloomTimeSec: bloomTimeSec, firstPour: firstPour, firstPourTimeMin: firstPourTimeMin, firstPourTimeSec: firstPourTimeSec, secondPour: secondPour, secondPourTimeMin: secondPourTimeMin, secondPourTimeSec: secondPourTimeSec, thirdPour: thirdPour, thirdPourTimeMin: thirdPourTimeMin, thirdPourTimeSec: thirdPourTimeSec, fourthPour: fourthPour, fourthPourTimeMin: fourthPourTimeMin, fourthPourTimeSec: fourthPourTimeSec, fifthPour: fifthPour, fifthPourTimeMin: fifthPourTimeMin, fifthPourTimeSec: fifthPourTimeSec)
                    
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
                if recipe.bloomTimeMin != nil {
                    bloomTimeMin = recipe.bloomTimeMin!
                }
                if recipe.bloomTimeSec != nil {
                    bloomTimeSec = recipe.bloomTimeSec!
                }
                if recipe.firstPour != nil {
                    firstPour = recipe.firstPour!
                }
                if recipe.firstPourTimeMin != nil {
                    firstPourTimeMin = recipe.firstPourTimeMin!
                }
                if recipe.firstPourTimeSec != nil {
                    firstPourTimeSec = recipe.firstPourTimeSec!
                }
                if recipe.secondPour != nil {
                    secondPour = recipe.secondPour!
                }
                if recipe.secondPourTimeMin != nil {
                    secondPourTimeMin = recipe.secondPourTimeMin!
                }
                if recipe.secondPourTimeSec != nil {
                    secondPourTimeSec = recipe.secondPourTimeSec!
                }
                if recipe.thirdPour != nil {
                    thirdPour = recipe.thirdPour!
                }
                if recipe.thirdPourTimeMin != nil {
                    thirdPourTimeMin = recipe.thirdPourTimeMin!
                }
                if recipe.thirdPourTimeSec != nil {
                    thirdPourTimeSec = recipe.thirdPourTimeSec!
                }
                if recipe.fourthPour != nil {
                    fourthPour = recipe.fourthPour!
                }
                if recipe.fourthPourTimeMin != nil {
                    fourthPourTimeMin = recipe.fourthPourTimeMin!
                }
                if recipe.fourthPourTimeSec != nil {
                    fourthPourTimeSec = recipe.fourthPourTimeSec!
                }
                if recipe.fifthPour != nil {
                    fifthPour = recipe.fifthPour!
                }
                if recipe.fifthPourTimeMin != nil {
                    fifthPourTimeMin = recipe.fifthPourTimeMin!
                }
                if recipe.fifthPourTimeSec != nil {
                    fifthPourTimeSec = recipe.fifthPourTimeSec!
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
                if bloomTimeMin.isEmpty || bloomTimeSec.isEmpty {
                    groupFilled = false
                }
            }
            if !firstPour.isEmpty {
                if firstPourTimeMin.isEmpty || firstPourTimeSec.isEmpty {
                    groupFilled = false
                }
            }
            if !secondPour.isEmpty {
                if secondPourTimeMin.isEmpty || secondPourTimeSec.isEmpty {
                    groupFilled = false
                }
            }
            if !thirdPour.isEmpty {
                if thirdPourTimeMin.isEmpty || thirdPourTimeSec.isEmpty {
                    groupFilled = false
                }
            }
            if !fourthPour.isEmpty {
                if fourthPourTimeMin.isEmpty || fourthPourTimeSec.isEmpty {
                    groupFilled = false
                }
            }
            if !fifthPour.isEmpty {
                if fifthPourTimeMin.isEmpty || fifthPourTimeSec.isEmpty {
                    groupFilled = false
                }
            }
            
            return amount.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || grindLevelLow.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || grindLevelHigh.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !groupFilled
        }
    }
}
