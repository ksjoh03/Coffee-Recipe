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
                if display {
                    HStack {
                        Image("Powder-icon")
                            .padding(.trailing, 5)
                        Text(model.displayRecipe?.grinder ?? "Grinder")
                            .font(.smallHeading)
                            .foregroundStyle(colorScheme == .dark ? .white : .black)
                        Spacer()
                    }
                    .padding(.bottom, 14)
                    
                    HStack {
                        Image("Waterdrop-icon")
                            .padding(.leading, 3)
                            .padding(.trailing, 7)
                        Text(model.displayRecipe?.tool ?? "Tool")
                            .font(.smallHeading)
                            .foregroundStyle(colorScheme == .dark ? .white : .black)
                        Spacer()
                    }
                    .padding(.bottom, 25)
                    
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Beans")
                                .font(.bigHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 10)
                            
                            Text("\(TextHelper.convertStat(model.displayRecipe!.amount))g")
                                .font(.infoText)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 35)
                            
                            Text("Grind Level")
                                .font(.bigHeading)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 10)
                            
                            Text("\(model.displayRecipe!.grindLevelLow) - \(model.displayRecipe!.grindLevelHigh)")
                                .font(.infoText)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .padding(.bottom, 35)
                            
                            if let extraction = model.displayRecipe!.extraction {
                                Text("Extraction")
                                    .font(.bigHeading)
                                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                                    .padding(.bottom, 10)
                                
                                Text("\(extraction)g")
                                    .font(.infoText)
                                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                                    .padding(.bottom, 35)
                            }
                            
                            if model.displayRecipe!.bloom != nil {
                                DripRecipeDetail(name: "b")
                            }
                            
                            if model.displayRecipe!.firstPour != nil {
                                DripRecipeDetail(name: "f")
                            }
                            
                            if model.displayRecipe!.secondPour != nil {
                                DripRecipeDetail(name: "s")
                            }
                            
                            if model.displayRecipe!.thirdPour != nil {
                                DripRecipeDetail(name: "t")
                            }
                            
                            if model.displayRecipe!.fourthPour != nil {
                                DripRecipeDetail(name: "o")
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
                                //TODO
                            }
                            .buttonStyle(.bordered)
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
            display = recipeExists( )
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
