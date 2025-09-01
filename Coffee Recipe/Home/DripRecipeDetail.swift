//
//  DripRecipeDetail.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/26/25.
//

import SwiftUI

struct DripRecipeDetail: View {
    
    @Environment(\.colorScheme) private var colorScheme
    @Environment(CoffeeModel.self) private var model
    
    var name: String
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                Text(name == "b" ? "Bloom" : name == "f" ? "1st Pour" : name == "s" ? "2nd Pour" : name == "t" ? "3rd Pour" : "4th Pour")
                    .font(.bigHeading)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                    .padding(.bottom, 10)
                
                Text("\(name == "b" ? model.displayRecipe?.bloom ?? "N/A" : name == "f" ? model.displayRecipe?.firstPour ?? "N/A" : name == "s" ? model.displayRecipe?.secondPour  ?? "N/A" : name == "t" ? model.displayRecipe?.thirdPour ?? "N/A" : model.displayRecipe?.fourthPour  ?? "N/A")g")
                    .font(.infoText)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
            }
            .frame(width: 150, alignment: .leading)
            .padding(.trailing, 30)
            
            
            VStack(alignment: .leading, spacing: 0) {
                Text("Time")
                    .font(.bigHeading)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                    .padding(.bottom, 10)
                
                Text("\(name == "b" ? model.displayRecipe?.bloomTimeMin ?? "0" : name == "f" ? model.displayRecipe?.firstPourTimeMin ?? "0" : name == "s" ? model.displayRecipe?.secondPourTimeMin ?? "0" : name == "t" ? model.displayRecipe?.thirdPourTimeMin ?? "0" : model.displayRecipe?.fourthPourTimeMin ?? "0"):\(Int(name == "b" ? model.displayRecipe?.bloomTimeSec ?? "0" : name == "f" ? model.displayRecipe?.firstPourTimeSec ?? "0" : name == "s" ? model.displayRecipe?.secondPourTimeSec ?? "0" : name == "t" ? model.displayRecipe?.thirdPourTimeSec ?? "0" : model.displayRecipe?.fourthPourTimeSec ?? "0")! < 10 ? "0" : "")\(name == "b" ? model.displayRecipe?.bloomTimeSec ?? "0" : name == "f" ? model.displayRecipe?.firstPourTimeSec ?? "0" : name == "s" ? model.displayRecipe?.secondPourTimeSec ?? "0" : name == "t" ? model.displayRecipe?.thirdPourTimeSec ?? "0" : model.displayRecipe?.fourthPourTimeSec ?? "0")")
                    .font(.infoText)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
            }
        }
        .padding(.bottom, 35)
    }
}

#Preview {
    DripRecipeDetail(name: "bloom")
}
