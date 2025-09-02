//
//  RecipeView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/21/25.
//

import SwiftUI

struct RecipeView: View {
    
    @Environment(CoffeeModel.self) private var model
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    @State var display = false
    @State private var newRecipe: Recipe?
    @State private var showCancel = false
    @State private var showFinished = false
    @State private var showBloom = false
    @State private var showFirst = false
    @State private var showSecond = false
    @State private var showThird = false
    @State private var showFourth = false
    @State private var showFifth = false
    @State private var startBloomTimer = false
    @State private var startFirstTimer = false
    @State private var startSecondTimer = false
    @State private var startThirdTimer = false
    @State private var startFourthTimer = false
    @State private var startFifthTimer = false
    @State private var bloomTag = 0
    @State private var firstTag = 0
    @State private var secondTag = 0
    @State private var thirdTag = 0
    @State private var fourthTag = 0
    @State private var fifthTag = 0
    
    var body: some View {
        ZStack {
            VStack {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        ZStack {
                            Circle()
                                .frame(width: 44)
                                .foregroundStyle(Color("Gray Sheet Button"))
                            
                            Image("Xmark")
                        }
                    }
                    
                    Spacer()
                    
                    Text(model.selectedBean?.name ?? "Coffee")
                        .foregroundStyle(colorScheme == .dark ? .white : .black)
                        .font(.system(size: 17, weight: .semibold))
                        .padding(.trailing, 44)
                    
                    Spacer()
                }
                .padding(16)
                .padding(.bottom, 20)
                
                VStack (alignment: .leading, spacing: 0){
                    HStack {
                        VStack (alignment: .leading, spacing: 0){
                            HStack {
                                Image("Powder-icon")
                                    .padding(.trailing, 5)
                                Text(model.data.currentGrinder ?? "Grinder")
                                    .font(.smallHeading)
                                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                                Spacer()
                            }
                            .padding(.bottom, 14)
                            
                            HStack {
                                Image("Waterdrop-icon")
                                    .padding(.leading, 3)
                                    .padding(.trailing, 7)
                                Text(model.data.currentTool ?? "Tool")
                                    .font(.smallHeading)
                                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                                Spacer()
                            }
                        }
                        
                        Spacer()
                        
                        if display {
                            Button("Edit") {
                                newRecipe = model.displayRecipe
                            }
                            .buttonStyle(.bordered)
                            .buttonBorderShape(.roundedRectangle(radius: 20))
                            .disabled(showCancel)
                        }
                    }
                    .padding(.bottom, 25)
                    
                    if display {
                        ScrollView(showsIndicators: false) {
                            VStack(alignment: .leading, spacing: 0) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 0) {
                                        Text("Beans")
                                            .font(.bigHeading)
                                            .foregroundStyle(colorScheme == .dark ? .white : .black)
                                            .padding(.bottom, 10)
                                        
                                        Text("\(model.displayRecipe?.amount ?? "N/A")g")
                                            .font(.infoText)
                                            .foregroundStyle(colorScheme == .dark ? .white : .black)
                                    }
                                    
                                    Spacer()
                                    
                                    if model.currentExtractionMode == "drip" {
                                        Button("Start") {
                                            if model.displayRecipe?.bloom != nil {
                                                if model.displayRecipe?.bloom != "" {
                                                    showBloom = true
                                                    showCancel = true
                                                }
                                            }
                                        }
                                        .buttonStyle(.borderedProminent)
                                        .buttonBorderShape(.roundedRectangle(radius: 20))
                                        .tint(.green)
                                        .disabled(showCancel)
                                    }
                                }
                                .padding(.bottom, 35)
                                
                                HStack {
                                    Text("Grind Level")
                                        .font(.bigHeading)
                                        .foregroundStyle(colorScheme == .dark ? .white : .black)
                                        .padding(.bottom, 10)
                                    
                                    Spacer()
                                    
                                    if model.currentExtractionMode == "drip" && self.showCancel {
                                        Button("Cancel") {
                                            reset()
                                        }
                                        .buttonStyle(.borderedProminent)
                                        .buttonBorderShape(.roundedRectangle(radius: 20))
                                        .tint(.red)
                                    }
                                }
                                
                                Text("\(model.displayRecipe?.grindLevelLow ?? "N/A") - \(model.displayRecipe?.grindLevelHigh ?? "N/A")")
                                    .font(.infoText)
                                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                                    .padding(.bottom, 35)
                                
                                if model.displayRecipe?.extraction != nil {
                                    if model.displayRecipe!.extraction != "" {
                                        Text("Extraction")
                                            .font(.bigHeading)
                                            .foregroundStyle(colorScheme == .dark ? .white : .black)
                                            .padding(.bottom, 10)
                                        
                                        Text("\(model.displayRecipe!.extraction!)g")
                                            .font(.infoText)
                                            .foregroundStyle(colorScheme == .dark ? .white : .black)
                                            .padding(.bottom, 35)
                                    }
                                }
                                
                                if model.displayRecipe?.bloom != nil {
                                    if model.displayRecipe!.bloom != "" {
                                        DripRecipeDetail(name: "b", tag: bloomTag)
                                    }
                                }
                                
                                if model.displayRecipe?.firstPour != nil {
                                    if model.displayRecipe!.firstPour != "" {
                                        DripRecipeDetail(name: "f", tag: firstTag)
                                    }
                                }
                                
                                if model.displayRecipe?.secondPour != nil {
                                    if model.displayRecipe!.secondPour != "" {
                                        DripRecipeDetail(name: "s", tag: secondTag)
                                    }
                                }
                                
                                if model.displayRecipe?.thirdPour != nil {
                                    if model.displayRecipe!.thirdPour != "" {
                                        DripRecipeDetail(name: "t", tag: thirdTag)
                                    }
                                }
                                
                                if model.displayRecipe?.fourthPour != nil {
                                    if model.displayRecipe!.fourthPour != "" {
                                        DripRecipeDetail(name: "o", tag: fourthTag)
                                    }
                                }
                                
                                if model.displayRecipe?.fifthPour != nil {
                                    if model.displayRecipe!.fifthPour != "" {
                                        DripRecipeDetail(name: "i", tag: fifthTag)
                                    }
                                }
                            }
                        }
                    }
                    else {
                        // No matching recipe
                        VStack(alignment: .center) {
                            Spacer()
                            HStack {
                                Spacer()
                                Button("Tap to add recipe") {
                                    newRecipe = Recipe(grinder: "", tool: "", amount: "", grindLevelLow: "", grindLevelHigh: "")
                                }
                                .buttonStyle(.bordered)
                                .buttonBorderShape(.roundedRectangle(radius: 20))
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                Spacer()
                            }
                            Spacer()
                        }
                    }
                }
                .padding(.horizontal, 30)
            }
            
            if self.showBloom {
                Button {
                    showBloom = false
                    startBloomTimer = true
                    bloomTag = 1
                } label: {
                    TimerButtonView(mode: "bloom", amount: model.displayRecipe?.bloom ?? "N/A")
                }

            }
            
            if self.showFirst {
                Button {
                    showFirst = false
                    startFirstTimer = true
                    firstTag = 1
                } label: {
                    TimerButtonView(mode: "first pour", amount: model.displayRecipe?.firstPour ?? "N/A")
                }

            }
            if self.showSecond {
                Button {
                    showSecond = false
                    startSecondTimer = true
                    secondTag = 1
                } label: {
                    TimerButtonView(mode: "second pour", amount: model.displayRecipe?.secondPour ?? "N/A")
                }

            }
            if self.showThird {
                Button {
                    showThird = false
                    startThirdTimer = true
                    thirdTag = 1
                } label: {
                    TimerButtonView(mode: "third pour", amount: model.displayRecipe?.thirdPour ?? "N/A")
                }

            }
            if self.showFourth {
                Button {
                    showFourth = false
                    startFourthTimer = true
                    fourthTag = 1
                } label: {
                    TimerButtonView(mode: "fourth pour", amount: model.displayRecipe?.fourthPour ?? "N/A")
                }
            }
            if self.showFifth {
                Button {
                    showFifth = false
                    startFifthTimer = true
                    fifthTag = 1
                } label: {
                    TimerButtonView(mode: "fifth pour", amount: model.displayRecipe?.fifthPour ?? "N/A")
                }
            }
            
            if self.showFinished {
                Button {
                    reset()
                    showFinished = false
                } label: {
                    HStack {
                        Spacer()
                        VStack(alignment: .center) {
                            Spacer()
                            
                            Text("Your Coffee is done! Enjoy!")
                                .font(.screenHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.horizontal, 20)
                                .padding(.bottom, 20)
                                                 
                            Spacer()
                        }
                        Spacer()
                    }
                    .background(
                        Color.black
                            .opacity(0.65)
                            .edgesIgnoringSafeArea(.all)
                    )
                }
            }
        }
        .onAppear {
            display = recipeExists()
        }
        .sheet(item: $newRecipe) { recipe in
            let isEdit = recipe.grinder.trimmingCharacters(in: .whitespacesAndNewlines) != "" && recipe.tool.trimmingCharacters(in: .whitespacesAndNewlines) != ""
            
            EditRecipeView(recipe: recipe, isEditMode: isEdit, display: $display)
                .presentationDetents([model.currentExtractionMode == "espresso" ? .fraction(0.5) : .fraction(1)])
        }
        .onReceive(timer) { time in
            if model.displayRecipe != nil {
                if self.startBloomTimer {
                    var bloomTime = Int(model.displayRecipe!.bloomTimeMin ?? "0")! * 60 + Int(model.displayRecipe!.bloomTimeSec ?? "0")!
                    if bloomTime > 0 {
                        bloomTime -= 1
                        model.displayRecipe!.bloomTimeMin = String(bloomTime / 60)
                        model.displayRecipe!.bloomTimeSec = String(bloomTime % 60)
                    }
                    else {
                        self.startBloomTimer = false
                        bloomTag = 2
                        if model.displayRecipe!.firstPour != nil {
                            if model.displayRecipe!.firstPour != "" {
                                self.showFirst = true
                            }
                            else {
                                showFinished = true
                            }
                        }
                        else {
                            showFinished = true
                        }
                    }
                }
                if self.startFirstTimer {
                    var firstTime = Int(model.displayRecipe!.firstPourTimeMin ?? "0")! * 60 + Int(model.displayRecipe!.firstPourTimeSec ?? "0")!
                    if firstTime > 0 {
                        firstTime -= 1
                        model.displayRecipe!.firstPourTimeMin = String(firstTime / 60)
                        model.displayRecipe!.firstPourTimeSec = String(firstTime % 60)
                    }
                    else {
                        self.startFirstTimer = false
                        firstTag = 2
                        if model.displayRecipe!.secondPour != nil {
                            if model.displayRecipe!.secondPour != "" {
                                self.showSecond = true
                            }
                            else {
                                showFinished = true
                            }
                        }
                        else {
                            showFinished = true
                        }
                    }
                }
                if self.startSecondTimer {
                    var secondTime = Int(model.displayRecipe!.secondPourTimeMin ?? "0")! * 60 + Int(model.displayRecipe!.secondPourTimeSec ?? "0")!
                    if secondTime > 0 {
                        secondTime -= 1
                        model.displayRecipe!.secondPourTimeMin = String(secondTime / 60)
                        model.displayRecipe!.secondPourTimeSec = String(secondTime % 60)
                    }
                    else {
                        self.startSecondTimer = false
                        secondTag = 2
                        if model.displayRecipe!.thirdPour != nil {
                            if model.displayRecipe!.thirdPour != "" {
                                self.showThird = true
                            }
                            else {
                                showFinished = true
                            }
                        }
                        else {
                            showFinished = true
                        }
                    }
                }
                if self.startThirdTimer {
                    var thirdTime = Int(model.displayRecipe!.thirdPourTimeMin ?? "0")! * 60 + Int(model.displayRecipe!.thirdPourTimeSec ?? "0")!
                    if thirdTime > 0 {
                        thirdTime -= 1
                        model.displayRecipe!.thirdPourTimeMin = String(thirdTime / 60)
                        model.displayRecipe!.thirdPourTimeSec = String(thirdTime % 60)
                    }
                    else {
                        self.startThirdTimer = false
                        thirdTag = 2
                        if model.displayRecipe!.fourthPour != nil {
                            if model.displayRecipe!.fourthPour != "" {
                                self.showFourth = true
                            }
                            else {
                                showFinished = true
                            }
                        }
                        else {
                            showFinished = true
                        }
                    }
                }
                if self.startFourthTimer {
                    var fourthTime = Int(model.displayRecipe!.fourthPourTimeMin ?? "0")! * 60 + Int(model.displayRecipe!.fourthPourTimeSec ?? "0")!
                    if fourthTime > 0 {
                        fourthTime -= 1
                        model.displayRecipe!.fourthPourTimeMin = String(fourthTime / 60)
                        model.displayRecipe!.fourthPourTimeSec = String(fourthTime % 60)
                    }
                    else {
                        self.startFourthTimer = false
                        fourthTag = 2
                        if model.displayRecipe!.fifthPour != nil {
                            if model.displayRecipe!.fifthPour != "" {
                                self.showFifth = true
                            }
                            else {
                                showFinished = true
                            }
                        }
                        else {
                            showFinished = true
                        }
                    }
                }
                if self.startFifthTimer {
                    var fifthTime = Int(model.displayRecipe!.fifthPourTimeMin ?? "0")! * 60 + Int(model.displayRecipe!.fifthPourTimeSec ?? "0")!
                    if fifthTime > 0 {
                        fifthTime -= 1
                        model.displayRecipe!.fifthPourTimeMin = String(fifthTime / 60)
                        model.displayRecipe!.fifthPourTimeSec = String(fifthTime % 60)
                    }
                    else {
                        self.startFifthTimer = false
                        fifthTag = 2
                        showFinished = true
                    }
                }
            }
        }
    }
    
    func recipeExists() -> Bool {
        if model.selectedBean!.recipes.isEmpty {
            return false
        }
        
        for recipe in model.selectedBean!.recipes {
            if recipe.grinder == model.data.currentGrinder && recipe.tool == model.data.currentTool {
                model.displayRecipe = recipe
                return true
            }
        }
        return false
    }
    
    func reset() {
        display = recipeExists()
        showBloom = false
        showFirst = false
        showSecond = false
        showThird = false
        showFourth = false
        showFifth = false
        startBloomTimer = false
        startFirstTimer = false
        startSecondTimer = false
        startThirdTimer = false
        startFourthTimer = false
        startFifthTimer = false
        bloomTag = 0
        firstTag = 0
        secondTag = 0
        thirdTag = 0
        fourthTag = 0
        fifthTag = 0
        showCancel = false
    }
}

#Preview {
    RecipeView()
}
