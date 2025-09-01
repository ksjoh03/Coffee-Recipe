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
    
    @State var display = false
    @State private var newRecipe: Recipe?
    
    var body: some View {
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
                    }
                }
                .padding(.bottom, 25)
                
                if display {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Beans")
                                .font(.bigHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 10)
                            
                            Text("\(model.displayRecipe?.amount ?? "N/A")g")
                                .font(.infoText)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 35)
                            
                            Text("Grind Level")
                                .font(.bigHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 10)
                            
                            Text("\(model.displayRecipe?.grindLevelLow ?? "N/A") - \(model.displayRecipe?.grindLevelHigh ?? "N/A")")
                                .font(.infoText)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 35)
                            
                            if let extraction = model.displayRecipe!.extraction {
                                if extraction != "" {
                                    Text("Extraction")
                                        .font(.bigHeading)
                                        .foregroundStyle(colorScheme == .dark ? .white : .black)
                                        .padding(.bottom, 10)
                                    
                                    Text("\(extraction)g")
                                        .font(.infoText)
                                        .foregroundStyle(colorScheme == .dark ? .white : .black)
                                        .padding(.bottom, 35)
                                }
                            }
                            
                            if model.displayRecipe?.bloom != nil {
                                if model.displayRecipe!.bloom != "" {
                                    DripRecipeDetail(name: "b")
                                }
                            }
                            
                            if model.displayRecipe?.firstPour != nil {
                                if model.displayRecipe!.firstPour != "" {
                                    DripRecipeDetail(name: "f")
                                }
                            }
                            
                            if model.displayRecipe?.secondPour != nil {
                                if model.displayRecipe!.secondPour != "" {
                                    DripRecipeDetail(name: "s")
                                }
                            }
                            
                            if model.displayRecipe?.thirdPour != nil {
                                if model.displayRecipe!.thirdPour != "" {
                                    DripRecipeDetail(name: "t")
                                }
                            }
                            
                            if model.displayRecipe?.fourthPour != nil {
                                if model.displayRecipe!.fourthPour != "" {
                                    DripRecipeDetail(name: "o")
                                }
                            }
                            
                            if model.displayRecipe?.fifthPour != nil {
                                if model.displayRecipe!.fifthPour != "" {
                                    DripRecipeDetail(name: "i")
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
        .onAppear {
            display = recipeExists()
        }
        .sheet(item: $newRecipe) { recipe in
            let isEdit = recipe.grinder.trimmingCharacters(in: .whitespacesAndNewlines) != "" && recipe.tool.trimmingCharacters(in: .whitespacesAndNewlines) != ""
            
            EditRecipeView(recipe: recipe, isEditMode: isEdit, display: $display)
                .presentationDetents([model.currentExtractionMode == "espresso" ? .fraction(0.5) : .fraction(1)])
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
}

#Preview {
    RecipeView()
}
